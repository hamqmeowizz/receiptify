import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:receiptify/app.dart';
import 'package:receiptify/core/constants/app_assets.dart';
import 'package:receiptify/core/theme/app_theme.dart';
import 'package:receiptify/models/receipt_data.dart';
import 'package:receiptify/models/receipt_image.dart';
import 'package:receiptify/screens/home/home_screen.dart';
import 'package:receiptify/screens/preview/preview_screen.dart';
import 'package:receiptify/screens/processing/processing_screen.dart';
import 'package:receiptify/screens/review/review_details_screen.dart';
import 'package:receiptify/screens/splash/splash_screen.dart';
import 'package:receiptify/screens/summary/summary_screen.dart';
import 'package:receiptify/services/mock_receipt_fixtures.dart';
import 'package:receiptify/widgets/neo_button.dart';
import 'package:receiptify/widgets/receipt_form_field.dart';
import 'package:receiptify/widgets/receipt_photo.dart';
import 'package:receiptify/widgets/receipt_summary_card.dart';

import 'support/controlled_processing_service.dart';
import 'support/fake_receipt_image_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final fixture = File('test/fixtures/receipt_assignment.png').absolute;
  late FakeReceiptImageService images;
  late ControlledProcessingService processing;

  ReceiptImage image(ReceiptImageSource source) => ReceiptImage(
    file: XFile(fixture.path),
    source: source,
    pixelWidth: 900,
    pixelHeight: 1350,
  );

  setUp(() {
    images = FakeReceiptImageService()
      ..onPick = (source) async => image(source);
    processing = ControlledProcessingService();
  });

  setUpAll(() async {
    final headings = FontLoader('ArchivoBlack')
      ..addFont(rootBundle.load('assets/fonts/ArchivoBlack-Regular.ttf'));
    final body = FontLoader('DMSans')
      ..addFont(rootBundle.load('assets/fonts/DMSans-Variable.ttf'));
    await Future.wait([headings.load(), body.load()]);
  });

  Future<void> prepare(
    WidgetTester tester, {
    Size size = const Size(393, 852),
    double textScale = 1,
    bool reducedMotion = true,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures(disableAnimations: reducedMotion);
    addTearDown(() {
      tester.view.resetDevicePixelRatio();
      tester.view.resetPhysicalSize();
      tester.view.resetPadding();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
      tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
    });
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    await tester.runAsync(() async {
      final context = tester.element(find.byType(MaterialApp));
      for (final asset in [
        AppAssets.runningMascot,
        AppAssets.scanningMascot,
        AppAssets.successMascot,
      ]) {
        if (context.mounted) await precacheImage(AssetImage(asset), context);
      }
      if (context.mounted) await precacheImage(FileImage(fixture), context);
    });
  }

  Future<void> pumpApp(
    WidgetTester tester, {
    Size size = const Size(393, 852),
    double textScale = 1,
  }) async {
    await prepare(tester, size: size, textScale: textScale);
    await tester.pumpWidget(
      ReceiptifyApp(
        key: const ValueKey('workflow-app'),
        imageService: images,
        processingService: processing,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  }

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  Future<ReceiptReviewSession> openReview(WidgetTester tester) async {
    await tap(tester, 'Choose from gallery');
    expect(find.byType(PreviewScreen), findsOneWidget);
    await tap(tester, 'Extract details');
    expect(find.byType(ProcessingScreen), findsOneWidget);
    processing.operations.last.complete();
    await tester.pumpAndSettle();
    return tester
        .widget<ReviewDetailsScreen>(find.byType(ReviewDetailsScreen))
        .session;
  }

  Finder input(String label) => find.descendant(
    of: find.byWidgetPredicate(
      (widget) => widget is ReceiptFormField && widget.label == label,
    ),
    matching: find.byType(TextField),
  );
  String value(WidgetTester tester, String label) =>
      tester.widget<TextField>(input(label)).controller!.text;

  Future<void> edit(WidgetTester tester, String label, String value) async {
    await tester.ensureVisible(input(label));
    await tester.enterText(input(label), value);
    await tester.pumpAndSettle();
  }

  Future<void> confirm(WidgetTester tester) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tap(tester, 'Confirm details');
  }

  Future<void> returnToReview(
    WidgetTester tester, {
    bool system = false,
  }) async {
    if (system) {
      await tester.binding.handlePopRoute();
    } else {
      await tester.ensureVisible(find.byTooltip('Back to Review details'));
      await tester.tap(find.byTooltip('Back to Review details'));
    }
    await tester.pumpAndSettle();
  }

  void expectOnlyHome() {
    expect(find.byType(HomeScreen), findsOneWidget);
    for (final type in [
      PreviewScreen,
      ProcessingScreen,
      ReviewDetailsScreen,
      SummaryScreen,
      SplashScreen,
    ]) {
      expect(find.byType(type, skipOffstage: false), findsNothing);
    }
  }

  testWidgets(
    'Valid confirmation shows all five corrected values using the same session/model',
    (tester) async {
      await pumpApp(tester);
      final session = await openReview(tester);
      await edit(tester, 'Merchant', " O'Neil & Sons (KL) ");
      await edit(tester, 'Date', '2024-02-29');
      await edit(tester, 'Currency', 'usd');
      await edit(tester, 'Total', '12.3');
      await edit(tester, 'Receipt number', ' 0001 / KL-2026 A ');
      await confirm(tester);
      expect(find.byType(SummaryScreen), findsOneWidget);
      expect(
        tester.widget<SummaryScreen>(find.byType(SummaryScreen)).session,
        same(session),
      );
      expect(
        tester
            .widget<ReceiptSummaryCard>(find.byType(ReceiptSummaryCard))
            .receipt,
        same(session.confirmed),
      );
      for (final text in [
        "O'Neil & Sons (KL)",
        '2024-02-29',
        'USD 12.30',
        '0001 / KL-2026 A',
        'Date',
        'Receipt no.',
        'Details confirmed',
        'Mock data',
      ]) {
        expect(find.text(text), findsOneWidget);
      }
      expect(find.text('Campus Print Shop'), findsNothing);
      expect(find.text('Receipt details confirmed.'), findsNothing);
      expect(tester.testTextInput.isVisible, isFalse);
      expect(session.extraction.merchant, 'Campus Print Shop');
      final mascot = tester.widget<Image>(
        find.byKey(const ValueKey('success-mascot')),
      );
      expect((mascot.image as AssetImage).assetName, AppAssets.successMascot);
      expect(mascot.fit, BoxFit.contain);
      expect(
        tester
            .widget<RawImage>(
              find.descendant(
                of: find.byKey(const ValueKey('success-mascot')),
                matching: find.byType(RawImage),
              ),
            )
            .image,
        isNotNull,
      );
    },
  );

  testWidgets(
    'Invalid confirmation stays on Review and preserves the current draft',
    (tester) async {
      await pumpApp(tester);
      final session = await openReview(tester);
      await edit(tester, 'Merchant', 'Edited shop');
      await edit(tester, 'Total', '-7.40');
      await confirm(tester);
      expect(find.byType(SummaryScreen, skipOffstage: false), findsNothing);
      expect(find.byType(ReviewDetailsScreen), findsOneWidget);
      expect(value(tester, 'Merchant'), 'Edited shop');
      expect(value(tester, 'Receipt number'), '');
      expect(session.confirmed, isNull);
    },
  );

  for (final (currency, amount, expected) in [
    ('MYR', '0', '0.00'),
    ('EUR', '7', '7.00'),
    ('GBP', '7.4', '7.40'),
    (
      'IDR',
      '999999999999999999999999999999.99',
      '999999999999999999999999999999.99',
    ),
  ]) {
    testWidgets(
      'Summary displays $currency $expected without rounding or truncation',
      (tester) async {
        await pumpApp(tester);
        await openReview(tester);
        await edit(tester, 'Receipt number', '0000123 / A-26');
        await edit(tester, 'Currency', currency.toLowerCase());
        await edit(tester, 'Total', amount);
        await confirm(tester);
        expect(find.text('$currency $expected'), findsOneWidget);
        expect(find.text('0000123 / A-26'), findsOneWidget);
        final paragraph = tester.renderObject<RenderParagraph>(
          find.byKey(const ValueKey('summary-total')),
        );
        expect(paragraph.didExceedMaxLines, isFalse);
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final system in [false, true]) {
    testWidgets(
      '${system ? 'Android' : 'Header'} Back preserves Review; reconfirmation refreshes one Summary',
      (tester) async {
        await pumpApp(tester);
        final session = await openReview(tester);
        final reviewState = tester.state(find.byType(ReviewDetailsScreen));
        await edit(tester, 'Receipt number', 'CPS-1024');
        await confirm(tester);
        final previous = session.confirmed;
        await returnToReview(tester, system: system);
        expect(
          tester.state(find.byType(ReviewDetailsScreen)),
          same(reviewState),
        );
        expect(
          tester.widget<ReceiptPhoto>(find.byType(ReceiptPhoto)).image,
          same(session.image),
        );
        expect(value(tester, 'Receipt number'), 'CPS-1024');
        expect(value(tester, 'Total'), '7.40');
        expect(find.text('Discard changes?'), findsNothing);
        await edit(tester, 'Merchant', 'Corrected campus shop');
        await edit(tester, 'Total', '18.5');
        await confirm(tester);
        expect(session.confirmed, isNot(same(previous)));
        expect(find.text('Corrected campus shop'), findsOneWidget);
        expect(find.text('MYR 18.50'), findsOneWidget);
        expect(find.byType(SummaryScreen, skipOffstage: false), findsOneWidget);
        expect(
          find.byType(ProcessingScreen, skipOffstage: false),
          findsNothing,
        );
        expect(processing.operations.length, 1);
        await returnToReview(tester, system: system);
        await edit(tester, 'Receipt number', 'New unsaved number');
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Discard changes?'), findsOneWidget);
        await tap(tester, 'Keep editing');
        expect(value(tester, 'Receipt number'), 'New unsaved number');
      },
    );
  }

  testWidgets('Rapid confirmation creates only one Summary route', (
    tester,
  ) async {
    await pumpApp(tester);
    await openReview(tester);
    await edit(tester, 'Receipt number', 'CPS-1024');
    final action = tester
        .widget<PrimaryButton>(
          find.widgetWithText(PrimaryButton, 'Confirm details'),
        )
        .onPressed!;
    action();
    action();
    action();
    await tester.pumpAndSettle();
    expect(find.byType(SummaryScreen, skipOffstage: false), findsOneWidget);
    await returnToReview(tester);
    expect(find.byType(ReviewDetailsScreen), findsOneWidget);
    expect(find.byType(SummaryScreen, skipOffstage: false), findsNothing);
  });

  testWidgets(
    'Scan another clears every receipt route and session while preserving Home and the source file',
    (tester) async {
      await pumpApp(tester);
      final homeState = tester.state(find.byType(HomeScreen));
      final session = await openReview(tester);
      final previewState = tester.state(
        find.byType(PreviewScreen, skipOffstage: false),
      );
      final originalBytes = await tester.runAsync(
        () => session.image.readBytes(),
      );
      await edit(tester, 'Merchant', 'First scan edited merchant');
      await edit(tester, 'Receipt number', '00001 / FIRST');
      await confirm(tester);
      final scan = tester
          .widget<PrimaryButton>(
            find.widgetWithText(PrimaryButton, 'Scan another receipt'),
          )
          .onPressed!;
      scan();
      scan();
      scan();
      await tester.pumpAndSettle();
      expectOnlyHome();
      expect(tester.state(find.byType(HomeScreen)), same(homeState));
      expect(previewState.mounted, isFalse);
      expect((previewState as dynamic).reviewSession, isNull);
      expect(session.confirmed, isNull);
      expect(images.recoveryCalls, 1);
      expect(
        Navigator.of(tester.element(find.byType(HomeScreen))).canPop(),
        isFalse,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expectOnlyHome();
      await tester.runAsync(() async {
        expect(await fixture.exists(), isTrue);
        expect(await session.image.readBytes(), originalBytes);
      });
      // A second scan starts fresh, and callbacks retained from the previous scan
      // cannot clear this new route or restore the old confirmed values.
      final next = await openReview(tester);
      expect(next, isNot(same(session)));
      expect(next.image, isNot(same(session.image)));
      expect(next.confirmed, isNull);
      expect(value(tester, 'Merchant'), 'Campus Print Shop');
      expect(value(tester, 'Receipt number'), '');
      scan();
      processing.operations.first.complete();
      await tester.pumpAndSettle();
      expect(find.byType(ReviewDetailsScreen), findsOneWidget);
      await edit(tester, 'Receipt number', '00002 / SECOND');
      await confirm(tester);
      expect(find.text('00002 / SECOND'), findsOneWidget);
      expect(find.text('00001 / FIRST'), findsNothing);
      await tap(tester, 'Scan another receipt');
      expectOnlyHome();
      expect(next.confirmed, isNull);
      expect(processing.operations.length, 2);
      expect(tester.takeException(), isNull);
    },
  );

  final merchant = List.filled(
    5,
    "Campus Print Shop & Student Stationery (Kuala Lumpur)",
  ).join(' ');
  final number = '0000/KL-${List.filled(15, '0123456789').join()} / A-2026';
  for (final (size, textScale) in [
    (const Size(320, 568), 1.0),
    (const Size(360, 640), 2.0),
    (const Size(393, 852), 2.0),
    (const Size(640, 360), 2.0),
    (const Size(800, 1024), 2.0),
  ]) {
    testWidgets(
      'Long values remain readable and Scan another stays accessible at $size, scale $textScale',
      (tester) async {
        await pumpApp(tester, size: size, textScale: textScale);
        await openReview(tester);
        await edit(tester, 'Merchant', merchant);
        await edit(tester, 'Receipt number', number);
        await edit(tester, 'Total', '123456789012345678901234567890.12');
        await confirm(tester);
        expect(find.text(merchant), findsOneWidget);
        expect(find.text(number), findsOneWidget);
        expect(
          find.text('MYR 123456789012345678901234567890.12'),
          findsOneWidget,
        );
        for (final text in [
          merchant,
          number,
          'MYR 123456789012345678901234567890.12',
        ]) {
          final paragraph = tester.renderObject<RenderParagraph>(
            find.text(text),
          );
          expect(paragraph.didExceedMaxLines, isFalse);
          expect(paragraph.size.width, lessThanOrEqualTo(size.width - 40));
        }
        final button = tester.getRect(
          find.widgetWithText(PrimaryButton, 'Scan another receipt'),
        );
        expect(button.top, greaterThanOrEqualTo(24));
        expect(button.bottom, lessThanOrEqualTo(size.height - 24));
        expect(button.height, greaterThanOrEqualTo(48));
        await tester.ensureVisible(find.text(number));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tap(tester, 'Scan another receipt');
        expectOnlyHome();
      },
    );
  }

  Future<void> pumpSummary(
    WidgetTester tester, {
    bool reducedMotion = true,
    bool isMock = true,
  }) async {
    await prepare(tester, reducedMotion: reducedMotion);
    final session =
        ReceiptReviewSession(
            image: image(ReceiptImageSource.gallery),
            extraction: MockReceiptFixtures.complete,
            isMock: isMock,
          )
          ..confirmed = ConfirmedReceipt(
            merchant: 'Campus Print Shop',
            date: DateTime(2026, 11, 20),
            currency: 'MYR',
            total: '7.4',
            receiptNumber: 'CPS-1024',
          );
    await tester.pumpWidget(
      MaterialApp(
        key: const ValueKey('summary-only'),
        theme: AppTheme.light,
        home: SummaryScreen(session: session),
      ),
    );
    await tester.pump();
  }

  testWidgets(
    'Reduced motion renders the complete Summary immediately without a running ticker',
    (tester) async {
      await pumpSummary(tester);
      final scale = tester
          .widget<ScaleTransition>(
            find.byKey(const ValueKey('success-mascot-entrance')),
          )
          .scale;
      expect(scale.value, 1);
      expect(find.text('MYR 7.40'), findsOneWidget);
      final fade = tester.widget<FadeTransition>(
        find
            .ancestor(
              of: find.byType(ReceiptSummaryCard),
              matching: find.byType(FadeTransition),
            )
            .first,
      );
      expect(fade.opacity.value, 1);
      expect(tester.binding.transientCallbackCount, 0);
      await tester.pump(const Duration(seconds: 3));
      expect(scale.value, 1);
      expect(tester.binding.hasScheduledFrame, isFalse);
    },
  );

  testWidgets(
    'Mascot/card entrance runs once, responds to reduced motion, and disposes cleanly',
    (tester) async {
      await pumpSummary(tester, reducedMotion: false);
      final scale = tester
          .widget<ScaleTransition>(
            find.byKey(const ValueKey('success-mascot-entrance')),
          )
          .scale;
      expect(scale.value, closeTo(0.93, 0.01));
      await tester.pump(const Duration(milliseconds: 250));
      expect(scale.value, greaterThan(0.99));
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      await tester.pump();
      expect(scale.value, 1);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: false);
      await tester.pumpAndSettle();
      expect(scale.value, 1);
      expect(tester.binding.transientCallbackCount, 0);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Non-mock session does not display a mock indicator', (
    tester,
  ) async {
    await pumpSummary(tester, isMock: false);
    expect(find.text('Mock data'), findsNothing);
  });
}
