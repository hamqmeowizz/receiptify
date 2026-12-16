import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:receiptify/core/theme/app_colors.dart';
import 'package:receiptify/core/theme/app_theme.dart';
import 'package:receiptify/core/theme/receipt_route.dart';
import 'package:receiptify/models/receipt_data.dart';
import 'package:receiptify/models/receipt_image.dart';
import 'package:receiptify/screens/preview/receipt_image_viewer.dart';
import 'package:receiptify/screens/review/review_details_screen.dart';
import 'package:receiptify/screens/summary/summary_screen.dart';
import 'package:receiptify/core/constants/app_assets.dart';
import 'package:receiptify/services/mock_receipt_fixtures.dart';
import 'package:receiptify/widgets/information_banner.dart';
import 'package:receiptify/widgets/receipt_form_field.dart';
import 'package:receiptify/widgets/receipt_photo.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final fixture = File('test/fixtures/receipt_assignment.png').absolute;
  late ReceiptReviewSession session;

  setUpAll(() async {
    final headings = FontLoader('ArchivoBlack')
      ..addFont(rootBundle.load('assets/fonts/ArchivoBlack-Regular.ttf'));
    final body = FontLoader('DMSans')
      ..addFont(rootBundle.load('assets/fonts/DMSans-Variable.ttf'));
    await Future.wait([headings.load(), body.load()]);
  });

  Finder field(String label) => find.byWidgetPredicate(
    (widget) => widget is ReceiptFormField && widget.label == label,
  );
  Finder input(String label) =>
      find.descendant(of: field(label), matching: find.byType(TextField));
  String value(WidgetTester tester, String label) =>
      tester.widget<TextField>(input(label)).controller!.text;

  Future<void> pumpReview(
    WidgetTester tester, {
    ExtractedReceipt? receipt,
    Size size = const Size(393, 852),
    double textScale = 1,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.view.resetPadding();
      tester.view.resetViewInsets();
      tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
    session = ReceiptReviewSession(
      image: ReceiptImage(
        file: XFile(fixture.path),
        source: ReceiptImageSource.gallery,
        pixelWidth: 900,
        pixelHeight: 1350,
      ),
      extraction: receipt ?? MockReceiptFixtures.missingReceiptNumber,
      isMock: true,
    );
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    await tester.runAsync(
      () async => precacheImage(
        FileImage(fixture),
        tester.element(find.byType(MaterialApp)),
      ),
    );
    await tester.runAsync(
      () async => precacheImage(
        const AssetImage(AppAssets.successMascot),
        tester.element(find.byType(MaterialApp)),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        key: const ValueKey('review-host'),
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                receiptRoute<void>(
                  context,
                  ReviewDetailsScreen(session: session),
                  '/review',
                ),
              ),
              child: const Text('Preview host'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Preview host'));
    await tester.pumpAndSettle();
  }

  Future<void> edit(WidgetTester tester, String label, String text) async {
    await tester.ensureVisible(input(label));
    await tester.enterText(input(label), text);
    await tester.pumpAndSettle();
  }

  Future<void> confirm(WidgetTester tester) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Confirm details'));
    await tester.tap(find.text('Confirm details'));
    await tester.pumpAndSettle();
    if (find.byType(SummaryScreen).evaluate().isNotEmpty) {
      expect(find.text('Receipt details confirmed.'), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }
  }

  Future<void> back(WidgetTester tester, {bool system = false}) async {
    if (system) {
      await tester.binding.handlePopRoute();
    } else {
      await tester.ensureVisible(find.byTooltip('Back to Preview'));
      await tester.tap(find.byTooltip('Back to Preview'));
    }
    await tester.pumpAndSettle();
  }

  final scenarios = [
    ('A', MockReceiptFixtures.missingReceiptNumber, 1, ['Receipt number']),
    ('B', MockReceiptFixtures.missingTotal, 1, ['Total']),
    ('C', MockReceiptFixtures.complete, 0, <String>[]),
    ('D', MockReceiptFixtures.multipleMissing, 2, ['Date', 'Receipt number']),
    (
      'E',
      MockReceiptFixtures.allUnreadable,
      5,
      ['Merchant', 'Date', 'Currency', 'Total', 'Receipt number'],
    ),
  ];
  for (final (name, receipt, count, missing) in scenarios) {
    testWidgets(
      'Scenario $name preserves actual values and marks $count missing fields',
      (tester) async {
        await pumpReview(tester, receipt: receipt);
        expect(find.text('Mock data'), findsOneWidget);
        expect(find.text("Couldn't read this field."), findsNWidgets(count));
        expect(find.text('null'), findsNothing);
        expect(
          find.byType(InformationBanner),
          count == 0 ? findsNothing : findsOneWidget,
        );
        if (count > 0) {
          expect(
            find.text(
              count == 1 ? '1 field needs review' : '$count fields need review',
            ),
            findsOneWidget,
          );
        }
        for (final label in missing) {
          expect(value(tester, label), '');
          final widget = tester.widget<TextField>(input(label));
          expect(widget.decoration!.fillColor, AppColors.amberSurface);
        }
        expect(
          tester.widget<ReceiptPhoto>(find.byType(ReceiptPhoto)).image,
          same(session.image),
        );
        if (name == 'A') {
          expect(value(tester, 'Merchant'), 'Campus Print Shop');
          expect(value(tester, 'Date'), '2026-11-20');
          expect(value(tester, 'Currency'), 'MYR');
          expect(value(tester, 'Total'), '7.40');
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'Correcting and clearing a missing field updates banner, helper and styling immediately',
    (tester) async {
      await pumpReview(tester);
      await edit(tester, 'Receipt number', '00012 / KL-A');
      expect(find.byType(InformationBanner), findsNothing);
      expect(find.text("Couldn't read this field."), findsNothing);
      expect(
        tester.widget<TextField>(input('Receipt number')).decoration!.fillColor,
        AppColors.white,
      );
      expect(session.extraction.receiptNumber, isNull);
      expect(session.extraction.unreadableFields, {ReceiptField.receiptNumber});
      await edit(tester, 'Receipt number', ' ');
      expect(find.text('1 field needs review'), findsOneWidget);
      expect(find.text("Couldn't read this field."), findsOneWidget);
    },
  );

  testWidgets(
    'Editing all fields confirms typed trimmed data while retaining immutable source and image',
    (tester) async {
      await pumpReview(tester);
      await edit(tester, 'Merchant', "  O'Neil & Sons (KL)  ");
      await edit(tester, 'Date', '2024-02-29');
      await edit(tester, 'Currency', 'sgd');
      await edit(tester, 'Total', '7.4');
      await edit(tester, 'Receipt number', '  0001 / KL-2026 A  ');
      expect(value(tester, 'Currency'), 'SGD');
      expect(value(tester, 'Total'), '7.40');
      await confirm(tester);
      expect(find.text('Receipt details confirmed.'), findsNothing);
      final confirmed = session.confirmed!;
      expect(confirmed.merchant, "O'Neil & Sons (KL)");
      expect(confirmed.date, DateTime(2024, 2, 29));
      expect(confirmed.currency, 'SGD');
      expect(confirmed.total, '7.40');
      expect(confirmed.receiptNumber, '0001 / KL-2026 A');
      expect(session.extraction.merchant, 'Campus Print Shop');
      expect(tester.testTextInput.isVisible, isFalse);
      await back(tester, system: true);
      expect(find.text('Discard changes?'), findsNothing);
      expect(find.text('Preview host'), findsOneWidget);
    },
  );

  testWidgets('Validation retains edits and focuses the first invalid field', (
    tester,
  ) async {
    await pumpReview(tester, receipt: MockReceiptFixtures.complete);
    await edit(tester, 'Merchant', '  ');
    await edit(tester, 'Date', '2026-02-30');
    await edit(tester, 'Currency', 'M1R');
    await edit(tester, 'Total', '-7.40');
    await confirm(tester);
    expect(session.confirmed, isNull);
    expect(find.text('4 fields need review'), findsOneWidget);
    expect(find.text('Enter the merchant name.'), findsOneWidget);
    expect(find.text('Enter a valid date as YYYY-MM-DD.'), findsOneWidget);
    expect(
      find.text('Use exactly three letters, such as MYR or USD.'),
      findsOneWidget,
    );
    expect(find.text('Enter zero or a positive amount.'), findsOneWidget);
    expect(
      tester.widget<TextField>(input('Merchant')).focusNode!.hasFocus,
      isTrue,
    );
    expect(value(tester, 'Receipt number'), 'CPS-1024');
    expect(value(tester, 'Date'), '2026-02-30');
    expect(
      tester.widget<TextField>(input('Date')).decoration!.fillColor,
      AppColors.errorSurface,
    );
  });

  testWidgets('Missing total stays empty until corrected to a valid zero', (
    tester,
  ) async {
    await pumpReview(tester, receipt: MockReceiptFixtures.missingTotal);
    await confirm(tester);
    expect(value(tester, 'Total'), '');
    expect(session.confirmed, isNull);
    expect(
      tester.widget<TextField>(input('Total')).focusNode!.hasFocus,
      isTrue,
    );
    await edit(tester, 'Total', '0');
    await confirm(tester);
    expect(session.confirmed!.total, '0.00');
    expect(find.byType(InformationBanner), findsNothing);
  });

  testWidgets(
    'Invalid decimal input is retained for correction and never silently truncated',
    (tester) async {
      await pumpReview(tester, receipt: MockReceiptFixtures.complete);
      for (final invalid in ['NaN', 'Infinity', '7..4', '7.401']) {
        await edit(tester, 'Total', invalid);
        await confirm(tester);
        expect(value(tester, 'Total'), invalid);
        expect(session.confirmed, isNull);
        expect(
          find.text('Use a number with up to two decimal places.'),
          findsOneWidget,
        );
      }
    },
  );

  testWidgets(
    'Date field and calendar action open a picker and preserve values on cancel',
    (tester) async {
      await pumpReview(tester);
      await tester.ensureVisible(input('Date'));
      await tester.tap(input('Date'));
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);
      expect(find.text('Discard changes?'), findsNothing);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(value(tester, 'Date'), '2026-11-20');
      await tester.tap(find.byTooltip('Choose receipt date'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('21').last);
      await tester.tap(find.text('Use date'));
      await tester.pumpAndSettle();
      expect(value(tester, 'Date'), '2026-11-21');
    },
  );

  for (final system in [false, true]) {
    testWidgets(
      '${system ? 'Android Back' : 'Header Back'} protects unsaved values and discards only on request',
      (tester) async {
        await pumpReview(tester);
        await edit(tester, 'Merchant', 'Edited merchant');
        await back(tester, system: system);
        expect(find.text('Discard changes?'), findsOneWidget);
        expect(
          find.text('Your changes to this receipt will be lost.'),
          findsOneWidget,
        );
        await tester.tap(find.text('Keep editing'));
        await tester.pumpAndSettle();
        expect(value(tester, 'Merchant'), 'Edited merchant');
        await back(tester, system: system);
        await tester.tap(find.text('Discard changes'));
        await tester.pumpAndSettle();
        expect(find.byType(ReviewDetailsScreen), findsNothing);
        expect(find.text('Preview host'), findsOneWidget);
        expect(session.confirmed, isNull);
      },
    );
  }

  testWidgets(
    'Untouched or semantically equivalent edits do not ask for discard',
    (tester) async {
      await pumpReview(tester, receipt: MockReceiptFixtures.complete);
      await edit(tester, 'Merchant', ' Campus Print Shop ');
      await edit(tester, 'Currency', 'myr');
      await edit(tester, 'Total', '7.4');
      await back(tester);
      expect(find.text('Discard changes?'), findsNothing);
      expect(find.byType(ReviewDetailsScreen), findsNothing);
    },
  );

  testWidgets('Restoring the original value clears dirty state', (
    tester,
  ) async {
    await pumpReview(tester);
    await edit(tester, 'Merchant', 'Changed');
    await edit(tester, 'Merchant', 'Campus Print Shop');
    await back(tester, system: true);
    expect(find.text('Discard changes?'), findsNothing);
    expect(find.byType(ReviewDetailsScreen), findsNothing);
  });

  testWidgets(
    'Receipt viewer never opens discard and preserves every edit and original image',
    (tester) async {
      await pumpReview(tester);
      await edit(tester, 'Receipt number', '0001-A');
      await edit(tester, 'Merchant', 'Edited shop');
      await tester.ensureVisible(find.text('View receipt'));
      await tester.tap(find.text('View receipt'));
      await tester.pumpAndSettle();
      expect(find.byType(ReceiptImageViewer), findsOneWidget);
      expect(find.text('Discard changes?'), findsNothing);
      expect(
        tester
            .widget<ReceiptImageViewer>(find.byType(ReceiptImageViewer))
            .image,
        same(session.image),
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(value(tester, 'Merchant'), 'Edited shop');
      expect(value(tester, 'Receipt number'), '0001-A');
      expect(find.byType(InformationBanner), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Keyboard Next and Done traverse fields and confirm', (
    tester,
  ) async {
    await pumpReview(tester, receipt: MockReceiptFixtures.complete);
    await edit(tester, 'Merchant', 'Keyboard shop');
    for (final next in ['Date', 'Currency', 'Total', 'Receipt number']) {
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(input(next)).focusNode!.hasFocus, isTrue);
    }
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(session.confirmed!.merchant, 'Keyboard shop');
    expect(tester.testTextInput.isVisible, isFalse);
  });

  for (final size in [
    const Size(320, 568),
    const Size(360, 640),
    const Size(393, 852),
    const Size(800, 1024),
    const Size(640, 360),
  ]) {
    testWidgets('Review scrolls safely with keyboard and 200% text at $size', (
      tester,
    ) async {
      await pumpReview(tester, size: size, textScale: 2);
      await edit(tester, 'Receipt number', '001 / A');
      tester.view.viewInsets = FakeViewPadding(bottom: size.height * 0.4);
      await tester.pumpAndSettle();
      await tester.ensureVisible(input('Receipt number'));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(input('Receipt number')).bottom,
        lessThanOrEqualTo(size.height * 0.6),
      );
      await confirm(tester);
      expect(session.confirmed!.receiptNumber, '001 / A');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      expect(tester.binding.transientCallbackCount, 0);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'Rotation and ordinary rebuild retain the edited draft and stack narrow fields',
    (tester) async {
      await pumpReview(tester);
      await edit(tester, 'Receipt number', '0001 A');
      final state = tester.state(find.byType(ReviewDetailsScreen));
      tester.view.physicalSize = const Size(640, 360);
      await tester.pumpAndSettle();
      expect(tester.state(find.byType(ReviewDetailsScreen)), same(state));
      expect(value(tester, 'Receipt number'), '0001 A');
      tester.view.physicalSize = const Size(320, 568);
      await tester.pumpAndSettle();
      expect(
        tester.getRect(field('Total')).top,
        greaterThan(tester.getRect(field('Currency')).bottom),
      );
      expect(value(tester, 'Receipt number'), '0001 A');
      expect(tester.takeException(), isNull);
    },
  );
}
