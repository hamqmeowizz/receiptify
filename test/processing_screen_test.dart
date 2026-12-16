import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:receiptify/core/constants/app_assets.dart';
import 'package:receiptify/core/theme/app_colors.dart';
import 'package:receiptify/core/theme/app_theme.dart';
import 'package:receiptify/models/receipt_image.dart';
import 'package:receiptify/screens/preview/preview_screen.dart';
import 'package:receiptify/screens/processing/processing_screen.dart';
import 'package:receiptify/screens/review/review_details_screen.dart';
import 'package:receiptify/screens/errors/processing_error_screen.dart';
import 'package:receiptify/widgets/neo_button.dart';
import 'package:receiptify/widgets/receipt_photo.dart';
import 'package:receiptify/widgets/receipt_scanning_illustration.dart';

import 'support/controlled_processing_service.dart';
import 'support/fake_receipt_image_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final fixture = File('test/fixtures/receipt_assignment.png').absolute;
  late ReceiptImage receipt;
  late ControlledProcessingService processing;

  setUp(() {
    receipt = ReceiptImage(
      file: XFile(fixture.path),
      source: ReceiptImageSource.gallery,
      pixelWidth: 900,
      pixelHeight: 1350,
    );
    processing = ControlledProcessingService();
  });

  setUpAll(() async {
    final headings = FontLoader('ArchivoBlack')
      ..addFont(rootBundle.load('assets/fonts/ArchivoBlack-Regular.ttf'));
    final body = FontLoader('DMSans')
      ..addFont(rootBundle.load('assets/fonts/DMSans-Variable.ttf'));
    await Future.wait([headings.load(), body.load()]);
  });

  Future<void> pumpPreview(
    WidgetTester tester, {
    Size size = const Size(393, 852),
    double textScale = 1,
    bool reducedMotion = true,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures(disableAnimations: reducedMotion);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.view.resetPadding();
      tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    await tester.runAsync(() async {
      final context = tester.element(find.byType(MaterialApp));
      await precacheImage(FileImage(fixture), context);
      if (context.mounted) {
        await precacheImage(
          const AssetImage(AppAssets.scanningMascot),
          context,
        );
      }
      if (context.mounted) {
        await precacheImage(
          const AssetImage(AppAssets.confusedMascot),
          context,
        );
      }
    });
    await tester.pumpWidget(
      MaterialApp(
        key: const ValueKey('preview-host'),
        theme: AppTheme.light,
        home: PreviewScreen(
          image: receipt,
          imageService: FakeReceiptImageService(),
          processingService: processing,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> extract(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Extract details'));
    await tester.tap(find.text('Extract details'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
  }

  ReceiptImage selectedImage(WidgetTester tester) =>
      tester.widget<ReceiptPhoto>(find.byType(ReceiptPhoto)).image;

  Future<void> cancel(WidgetTester tester) async {
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Extract navigates with the exact original object and correct scanning asset',
    (tester) async {
      await pumpPreview(tester);
      await extract(tester);
      expect(find.byType(ProcessingScreen), findsOneWidget);
      expect(
        tester.widget<ProcessingScreen>(find.byType(ProcessingScreen)).image,
        same(receipt),
      );
      expect(processing.images.single, same(receipt));
      expect(find.text('Extracting'), findsOneWidget);
      expect(find.text('Reading your receipt\u2026'), findsOneWidget);
      expect(find.text('This may take a moment.'), findsOneWidget);
      final mascot = tester.widget<Image>(
        find.byKey(const ValueKey('scanning-mascot')),
      );
      expect((mascot.image as AssetImage).assetName, AppAssets.scanningMascot);
      expect(
        tester
            .widget<RawImage>(
              find.descendant(
                of: find.byKey(const ValueKey('scanning-mascot')),
                matching: find.byType(RawImage),
              ),
            )
            .image,
        isNotNull,
      );
      await cancel(tester);
    },
  );

  testWidgets(
    'Success replaces Processing with Review and Back restores the original Preview',
    (tester) async {
      await pumpPreview(tester);
      final previewState = tester.state(find.byType(PreviewScreen));
      await extract(tester);
      processing.operations.single.complete();
      await tester.pumpAndSettle();
      expect(find.byType(ProcessingScreen), findsNothing);
      expect(find.byType(ReviewDetailsScreen), findsOneWidget);
      final session = tester
          .widget<ReviewDetailsScreen>(find.byType(ReviewDetailsScreen))
          .session;
      expect(session.image, same(receipt));
      expect(session.extraction.receiptNumber, isNull);
      expect(session.isMock, isTrue);
      expect((previewState as dynamic).reviewSession, same(session));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(tester.state(find.byType(PreviewScreen)), same(previewState));
      expect(selectedImage(tester), same(receipt));
      expect(find.text('Processing simulation complete.'), findsNothing);
      await tester.runAsync(
        () async =>
            expect(await receipt.readBytes(), await fixture.readAsBytes()),
      );
      expect(processing.operations.single.cancelCalls, 0);
    },
  );

  testWidgets(
    'Cancel stops the controller immediately, cancels work, and leaks no ticker',
    (tester) async {
      await pumpPreview(tester, reducedMotion: false);
      await extract(tester);
      final controller =
          tester
                  .widget<ReceiptScanningIllustration>(
                    find.byType(ReceiptScanningIllustration),
                  )
                  .animation
              as AnimationController;
      expect(controller.isAnimating, isTrue);
      await tester.tap(find.text('Cancel'));
      expect(controller.isAnimating, isFalse);
      expect(processing.operations.single.cancelCalls, 1);
      await tester.pumpAndSettle();
      expect(find.byType(ReviewDetailsScreen), findsNothing);
      expect(selectedImage(tester), same(receipt));
      expect(find.byType(SnackBar), findsNothing);
      expect(tester.binding.transientCallbackCount, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Android Back invalidates work and returns silently to Preview', (
    tester,
  ) async {
    await pumpPreview(tester);
    await extract(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(processing.operations.single.cancelCalls, 1);
    expect(find.byType(ProcessingScreen), findsNothing);
    expect(find.byType(ReviewDetailsScreen), findsNothing);
    expect(selectedImage(tester), same(receipt));
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets(
    'Rapid repeated extraction callbacks create only one request and route',
    (tester) async {
      await pumpPreview(tester);
      final action = tester
          .widget<PrimaryButton>(find.byType(PrimaryButton))
          .onPressed!;
      action();
      action();
      action();
      await tester.pump();
      expect(processing.operations.length, 1);
      expect(
        find.byType(ProcessingScreen, skipOffstage: false),
        findsOneWidget,
      );
      await cancel(tester);
    },
  );

  for (final useBack in [false, true]) {
    testWidgets(
      'Immediate retry survives late completion after ${useBack ? 'Back' : 'Cancel'}',
      (tester) async {
        processing.ignoreCancellation = true;
        await pumpPreview(tester);
        await extract(tester);
        final previous = processing.operations.single;
        if (useBack) {
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
        } else {
          await cancel(tester);
        }
        await extract(tester);
        expect(processing.operations.length, 2);
        previous.complete();
        await tester.pump();
        expect(find.byType(ProcessingScreen), findsOneWidget);
        expect(find.byType(ReviewDetailsScreen), findsNothing);
        expect(find.text('Processing simulation complete.'), findsNothing);
        expect(processing.operations.last.cancelCalls, 0);
        processing.operations.last.complete();
        await tester.pumpAndSettle();
        expect(find.byType(ProcessingScreen), findsNothing);
        expect(find.byType(ReviewDetailsScreen), findsOneWidget);
        expect(find.text('Processing simulation complete.'), findsNothing);
        expect(selectedImage(tester), same(receipt));
      },
    );
  }

  testWidgets('A completion queued just before Cancel cannot show success', (
    tester,
  ) async {
    await pumpPreview(tester);
    await extract(tester);
    processing.operations.single.complete();
    tester.widget<SecondaryButton>(find.byType(SecondaryButton)).onPressed!();
    await tester.pumpAndSettle();
    expect(find.byType(ProcessingScreen), findsNothing);
    expect(find.byType(ReviewDetailsScreen), findsNothing);
    expect(find.text('Processing simulation complete.'), findsNothing);
    expect(selectedImage(tester), same(receipt));
  });

  testWidgets('Disposal cancels work and late completion cannot navigate', (
    tester,
  ) async {
    processing.ignoreCancellation = true;
    await pumpPreview(tester, reducedMotion: false);
    await extract(tester);
    final operation = processing.operations.single;
    await tester.pumpWidget(const SizedBox());
    expect(operation.cancelCalls, 1);
    operation.complete();
    await tester.pump(const Duration(seconds: 5));
    expect(find.byType(PreviewScreen), findsNothing);
    expect(tester.binding.transientCallbackCount, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Reduced motion keeps a static illustration, dots, and clear loading copy',
    (tester) async {
      await pumpPreview(tester);
      await extract(tester);
      final illustration = tester.widget<ReceiptScanningIllustration>(
        find.byType(ReceiptScanningIllustration),
      );
      expect(
        (illustration.animation as AnimationController).isAnimating,
        isFalse,
      );
      final transform = find.byKey(const ValueKey('scanning-mascot-float'));
      final before = tester.widget<Transform>(transform).transform.clone();
      for (var index = 0; index < 3; index++) {
        final dot = tester.widget<Container>(
          find.byKey(ValueKey('processing-dot-$index')),
        );
        expect(
          (dot.decoration as BoxDecoration).color,
          index == 1 ? AppColors.lime : AppColors.ink,
        );
      }
      await tester.pump(const Duration(seconds: 1));
      expect(tester.widget<Transform>(transform).transform, before);
      expect(find.text('Reading your receipt\u2026'), findsOneWidget);
      expect(tester.binding.hasScheduledFrame, isFalse);
      await cancel(tester);
    },
  );

  testWidgets(
    'Scanning reverses, floats, and sequences dots without rebuilding the screen',
    (tester) async {
      await pumpPreview(tester, reducedMotion: false);
      await extract(tester);
      final heading = tester.widget<Text>(find.text('Extracting'));
      final line =
          tester
                  .widget<CustomPaint>(
                    find.byKey(const ValueKey('scanning-line')),
                  )
                  .painter!
              as ScanningLinePainter;
      final early = line.position;
      final floatBefore = tester
          .widget<Transform>(
            find.byKey(const ValueKey('scanning-mascot-float')),
          )
          .transform
          .clone();
      final dotBefore = tester
          .widget<Container>(find.byKey(const ValueKey('processing-dot-1')))
          .decoration;
      await tester.pump(const Duration(milliseconds: 600));
      final lower = line.position;
      expect(lower, greaterThan(early));
      expect(
        tester
            .widget<Transform>(
              find.byKey(const ValueKey('scanning-mascot-float')),
            )
            .transform,
        isNot(floatBefore),
      );
      expect(
        tester
            .widget<Container>(find.byKey(const ValueKey('processing-dot-1')))
            .decoration,
        isNot(dotBefore),
      );
      await tester.pump(const Duration(milliseconds: 1200));
      expect(line.position, lessThan(lower));
      expect(tester.widget<Text>(find.text('Extracting')), same(heading));
      await cancel(tester);
      expect(tester.binding.transientCallbackCount, 0);
    },
  );

  testWidgets(
    'Changing reduced-motion preferences does not restart processing',
    (tester) async {
      await pumpPreview(tester, reducedMotion: false);
      await extract(tester);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      await tester.pump();
      var illustration = tester.widget<ReceiptScanningIllustration>(
        find.byType(ReceiptScanningIllustration),
      );
      expect(illustration.motionEnabled, isFalse);
      expect(
        (illustration.animation as AnimationController).isAnimating,
        isFalse,
      );
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: false);
      await tester.pump();
      illustration = tester.widget<ReceiptScanningIllustration>(
        find.byType(ReceiptScanningIllustration),
      );
      expect(
        (illustration.animation as AnimationController).isAnimating,
        isTrue,
      );
      expect(processing.operations.length, 1);
      await cancel(tester);
    },
  );

  for (final startFailure in [false, true]) {
    testWidgets(
      'Service ${startFailure ? 'start' : 'future'} failure returns safely and allows retry',
      (tester) async {
        if (startFailure) {
          processing.startError = StateError('Test startup failure');
        }
        await pumpPreview(tester);
        await extract(tester);
        if (!startFailure) processing.operations.single.fail();
        await tester.pumpAndSettle();
        expect(find.byType(ProcessingScreen), findsNothing);
        expect(find.byType(ProcessingErrorScreen), findsOneWidget);
        expect(
          tester
              .widget<ProcessingErrorScreen>(find.byType(ProcessingErrorScreen))
              .image,
          same(receipt),
        );
        expect(find.text("Couldn't read receipt"), findsOneWidget);
        await tester.tap(find.byTooltip('Back to Preview'));
        await tester.pumpAndSettle();
        expect(selectedImage(tester), same(receipt));
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final size in [
    const Size(320, 568),
    const Size(360, 640),
    const Size(393, 852),
    const Size(430, 932),
    const Size(800, 1024),
    const Size(640, 360),
  ]) {
    testWidgets(
      'Cancel stays visible at $size with 200% text and no overflow',
      (tester) async {
        await pumpPreview(tester, size: size, textScale: 2);
        await extract(tester);
        final button = tester.getRect(find.byType(SecondaryButton));
        expect(button.top, greaterThanOrEqualTo(24));
        expect(button.bottom, lessThanOrEqualTo(size.height - 24));
        expect(button.height, greaterThanOrEqualTo(48));
        await cancel(tester);
        expect(selectedImage(tester), same(receipt));
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('Compact Preview fits both actions and keeps the full receipt', (
    tester,
  ) async {
    await pumpPreview(tester, size: const Size(360, 640));
    final primary = tester.getRect(find.byType(PrimaryButton));
    final secondary = tester.getRect(find.byType(SecondaryButton));
    expect(primary.top, greaterThanOrEqualTo(24));
    expect(secondary.bottom, lessThanOrEqualTo(616));
    expect(
      tester
          .widget<Image>(
            find.descendant(
              of: find.byType(ReceiptPhoto),
              matching: find.byType(Image),
            ),
          )
          .fit,
      BoxFit.contain,
    );
  });

  testWidgets(
    'Regular Preview retains its approved image height and button gap',
    (tester) async {
      await pumpPreview(tester);
      final card = tester.getSize(
        find.bySemanticsLabel('Enlarge receipt image'),
      );
      expect(card.height, closeTo((852 - 48) * 0.46, 0.01));
      final gap =
          tester.getRect(find.byType(SecondaryButton)).top -
          tester.getRect(find.byType(PrimaryButton)).bottom;
      expect(gap, 16);
    },
  );
}
