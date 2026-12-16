import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:receiptify/app.dart';
import 'package:receiptify/core/constants/app_assets.dart';
import 'package:receiptify/core/constants/design_tokens.dart';
import 'package:receiptify/models/receipt_image.dart';
import 'package:receiptify/models/receipt_image_failure.dart';
import 'package:receiptify/screens/home/home_screen.dart';
import 'package:receiptify/screens/preview/preview_screen.dart';
import 'package:receiptify/screens/processing/processing_screen.dart';
import 'package:receiptify/screens/review/review_details_screen.dart';
import 'package:receiptify/services/receipt_processing_service.dart';
import 'package:receiptify/screens/preview/receipt_image_viewer.dart';
import 'package:receiptify/screens/splash/splash_screen.dart';
import 'package:receiptify/widgets/neo_button.dart';
import 'package:receiptify/widgets/receipt_photo.dart';

import 'support/fake_receipt_image_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final fixture = File('test/fixtures/receipt_assignment.png').absolute;
  late FakeReceiptImageService service;

  ReceiptImage image(ReceiptImageSource source, {String? path}) => ReceiptImage(
    file: XFile(path ?? fixture.path),
    source: source,
    pixelWidth: 900,
    pixelHeight: 1350,
  );

  setUp(() => service = FakeReceiptImageService());
  setUpAll(() async {
    final headings = FontLoader('ArchivoBlack')
      ..addFont(rootBundle.load('assets/fonts/ArchivoBlack-Regular.ttf'));
    final body = FontLoader('DMSans')
      ..addFont(rootBundle.load('assets/fonts/DMSans-Variable.ttf'));
    await Future.wait([headings.load(), body.load()]);
  });

  Future<void> pumpApp(
    WidgetTester tester, {
    Size size = const Size(393, 852),
    double textScale = 1,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
    await tester.pumpWidget(ReceiptifyApp(imageService: service));
    await tester.runAsync(() async {
      final context = tester.element(find.byType(MaterialApp));
      await precacheImage(const AssetImage(AppAssets.runningMascot), context);
      if (context.mounted) await precacheImage(FileImage(fixture), context);
      if (context.mounted) {
        await precacheImage(
          const AssetImage(AppAssets.scanningMascot),
          context,
        );
      }
    });
    await tester.pump();
    await tester.pump(MotionTokens.splashEntrance);
    await tester.pump();
    await tester.pump(MotionTokens.splashTransition);
    await tester.pumpAndSettle();
  }

  Future<void> tapLabel(WidgetTester tester, String label) async {
    final target = find.text(label);
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> completeSimulation(WidgetTester tester) async {
    expect(find.byType(ProcessingScreen), findsOneWidget);
    await tester.pump(MockReceiptProcessingService.defaultDuration);
    await tester.pumpAndSettle();
    expect(find.byType(ReviewDetailsScreen), findsOneWidget);
    await tester.tap(find.byTooltip('Back to Preview'));
    await tester.pumpAndSettle();
    expect(find.byType(PreviewScreen), findsOneWidget);
  }

  for (final source in ReceiptImageSource.values) {
    testWidgets(
      '$source selection opens one Preview and returns to Home without Splash',
      (tester) async {
        final receipt = image(source);
        service.onPick = (_) async => receipt;
        await pumpApp(tester);
        await tapLabel(
          tester,
          source == ReceiptImageSource.camera
              ? 'Take photo'
              : 'Choose from gallery',
        );
        expect(service.requestedSources, [source]);
        expect(find.byType(PreviewScreen), findsOneWidget);
        expect(find.text('Is everything in focus?'), findsOneWidget);
        expect(
          find.text(
            source == ReceiptImageSource.camera
                ? 'Retake photo'
                : 'Change photo',
          ),
          findsOneWidget,
        );
        final photo = tester.widget<ReceiptPhoto>(find.byType(ReceiptPhoto));
        expect(photo.image, same(receipt));
        await tapLabel(tester, 'Extract details');
        await completeSimulation(tester);
        expect(find.text('Processing simulation complete.'), findsNothing);
        await tester.runAsync(() async {
          expect(await receipt.readBytes(), await fixture.readAsBytes());
        });
        await tester.tap(find.byTooltip('Back to Home'));
        await tester.pumpAndSettle();
        expect(find.byType(PreviewScreen), findsNothing);
        expect(find.byType(HomeScreen), findsOneWidget);
        expect(find.byType(SplashScreen), findsNothing);
        expect(
          Navigator.of(tester.element(find.byType(HomeScreen))).canPop(),
          isFalse,
        );
      },
    );

    testWidgets('$source cancellation stays on Home silently', (tester) async {
      await pumpApp(tester);
      await tapLabel(
        tester,
        source == ReceiptImageSource.camera
            ? 'Take photo'
            : 'Choose from gallery',
      );
      expect(find.byType(PreviewScreen), findsNothing);
      expect(find.byType(Dialog), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets(
      '$source replacement cancellation preserves the prior image; success updates in place',
      (tester) async {
        final first = image(source);
        final second = image(source);
        var count = 0;
        service.onPick = (_) async => switch (count++) {
          0 => first,
          1 => null,
          _ => second,
        };
        await pumpApp(tester);
        await tapLabel(
          tester,
          source == ReceiptImageSource.camera
              ? 'Take photo'
              : 'Choose from gallery',
        );
        final replaceLabel = source == ReceiptImageSource.camera
            ? 'Retake photo'
            : 'Change photo';
        await tapLabel(tester, replaceLabel);
        expect(
          tester.widget<ReceiptPhoto>(find.byType(ReceiptPhoto)).image,
          same(first),
        );
        expect(find.byType(Dialog), findsNothing);
        await tapLabel(tester, replaceLabel);
        expect(
          tester.widget<ReceiptPhoto>(find.byType(ReceiptPhoto)).image,
          same(second),
        );
        expect(find.byType(PreviewScreen, skipOffstage: false), findsOneWidget);
        expect(service.requestedSources, [source, source, source]);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(HomeScreen), findsOneWidget);
        expect(find.byType(PreviewScreen), findsNothing);
      },
    );
  }

  testWidgets('Repeated Home taps launch only one picker and one Preview', (
    tester,
  ) async {
    final pending = Completer<ReceiptImage?>();
    service.onPick = (_) => pending.future;
    await pumpApp(tester);
    await tester.tap(find.text('Take photo'));
    await tester.pump();
    await tester.tap(find.text('Take photo'));
    await tester.tap(find.text('Choose from gallery'));
    expect(service.requestedSources.length, 1);
    pending.complete(image(ReceiptImageSource.camera));
    await tester.pumpAndSettle();
    expect(find.byType(PreviewScreen, skipOffstage: false), findsOneWidget);
  });

  testWidgets(
    'Repeated replacement taps launch one picker and retain Preview',
    (tester) async {
      service.onPick = (_) async => image(ReceiptImageSource.gallery);
      await pumpApp(tester);
      await tapLabel(tester, 'Choose from gallery');
      final pending = Completer<ReceiptImage?>();
      service.onPick = (_) => pending.future;
      await tapLabel(tester, 'Change photo');
      await tapLabel(tester, 'Change photo');
      expect(service.requestedSources.length, 2);
      pending.complete(null);
      await tester.pumpAndSettle();
      expect(find.byType(PreviewScreen, skipOffstage: false), findsOneWidget);
    },
  );

  testWidgets('Recovered Android picker image opens Preview once', (
    tester,
  ) async {
    service.onRecover = () async => image(ReceiptImageSource.camera);
    await pumpApp(tester);
    expect(service.recoveryCalls, 1);
    expect(find.byType(PreviewScreen), findsOneWidget);
    expect(find.text('Retake photo'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(service.recoveryCalls, 1);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  for (final entry in {
    ReceiptImageFailureKind.cameraDenied: 'Camera access is off',
    ReceiptImageFailureKind.photosDenied: 'Photo access is off',
    ReceiptImageFailureKind.cameraUnavailable: 'Camera unavailable',
    ReceiptImageFailureKind.invalidImage: 'Can’t read this image',
    ReceiptImageFailureKind.loadingFailed: 'Photo couldn’t load',
    ReceiptImageFailureKind.unexpected: 'Couldn’t open the photo',
  }.entries) {
    testWidgets('${entry.key} shows a branded recovery dialog', (tester) async {
      service.onPick = (source) async =>
          throw ReceiptImageFailure(entry.key, source: source);
      await pumpApp(tester);
      await tapLabel(tester, 'Take photo');
      expect(find.text(entry.value), findsOneWidget);
      expect(find.byType(Dialog), findsOneWidget);
      await tapLabel(tester, 'Close');
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(PreviewScreen), findsNothing);
    });
  }

  testWidgets(
    'Camera denial can recover through gallery without duplicate navigation',
    (tester) async {
      service.onPick = (source) async {
        if (source == ReceiptImageSource.camera) {
          throw ReceiptImageFailure(
            ReceiptImageFailureKind.cameraDenied,
            source: source,
          );
        }
        return image(source);
      };
      await pumpApp(tester);
      await tapLabel(tester, 'Take photo');
      await tester.tap(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.text('Choose from gallery'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(PreviewScreen, skipOffstage: false), findsOneWidget);
      expect(service.requestedSources, [
        ReceiptImageSource.camera,
        ReceiptImageSource.gallery,
      ]);
    },
  );

  testWidgets('A replacement failure preserves the previous usable image', (
    tester,
  ) async {
    final first = image(ReceiptImageSource.gallery);
    service.onPick = (_) async => first;
    await pumpApp(tester);
    await tapLabel(tester, 'Choose from gallery');
    service.onPick = (source) async => throw ReceiptImageFailure(
      ReceiptImageFailureKind.invalidImage,
      source: source,
    );
    await tapLabel(tester, 'Change photo');
    await tapLabel(tester, 'Close');
    expect(
      tester.widget<ReceiptPhoto>(find.byType(ReceiptPhoto)).image,
      same(first),
    );
    await tapLabel(tester, 'Extract details');
    await completeSimulation(tester);
    expect(find.text('Processing simulation complete.'), findsNothing);
  });

  testWidgets(
    'An image render failure shows recovery and disables extraction',
    (tester) async {
      service.onPick = (_) async => image(
        ReceiptImageSource.gallery,
        path: '${fixture.parent.path}/missing.png',
      );
      await pumpApp(tester);
      await tapLabel(tester, 'Choose from gallery');
      await tester.runAsync(
        () async => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Photo couldn’t load'), findsOneWidget);
      await tapLabel(tester, 'Close');
      expect(
        tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
        isNull,
      );
      expect(find.text('Change photo'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Viewer supports pinch, pan, double-tap reset, and Close to Preview',
    (tester) async {
      service.onPick = (_) async => image(ReceiptImageSource.gallery);
      await pumpApp(tester);
      await tapLabel(tester, 'Choose from gallery');
      await tester.tap(find.bySemanticsLabel('Enlarge receipt image'));
      await tester.pumpAndSettle();
      expect(find.byType(ReceiptImageViewer), findsOneWidget);
      final viewer = tester.widget<InteractiveViewer>(
        find.byType(InteractiveViewer),
      );
      final centre = tester.getCenter(find.byType(InteractiveViewer));
      final left = await tester.startGesture(
        centre - const Offset(40, 0),
        pointer: 1,
      );
      final right = await tester.startGesture(
        centre + const Offset(40, 0),
        pointer: 2,
      );
      await tester.pump();
      await left.moveBy(const Offset(-50, 0));
      await right.moveBy(const Offset(50, 0));
      await tester.pump();
      await left.up();
      await right.up();
      await tester.pumpAndSettle();
      expect(
        viewer.transformationController!.value.getMaxScaleOnAxis(),
        greaterThan(1),
      );
      final beforePan = viewer.transformationController!.value.clone();
      await tester.drag(find.byType(InteractiveViewer), const Offset(35, 40));
      await tester.pumpAndSettle();
      expect(viewer.transformationController!.value, isNot(beforePan));
      await tester.tapAt(centre);
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tapAt(centre);
      await tester.pumpAndSettle();
      expect(viewer.transformationController!.value.getMaxScaleOnAxis(), 1);
      await tester.tap(find.byTooltip('Close image viewer'));
      await tester.pumpAndSettle();
      expect(find.byType(ReceiptImageViewer), findsNothing);
      expect(find.byType(PreviewScreen), findsOneWidget);
    },
  );

  for (final size in [
    const Size(320, 568),
    const Size(360, 640),
    const Size(393, 852),
    const Size(640, 360),
  ]) {
    testWidgets('Preview actions remain reachable at $size with large text', (
      tester,
    ) async {
      service.onPick = (_) async => image(ReceiptImageSource.gallery);
      await pumpApp(tester, size: size, textScale: 2);
      await tapLabel(tester, 'Choose from gallery');
      await tapLabel(tester, 'Extract details');
      await completeSimulation(tester);
      expect(find.text('Processing simulation complete.'), findsNothing);
      ScaffoldMessenger.of(tester.element(find.byType(PreviewScreen)))
          .removeCurrentSnackBar();
      await tester.pumpAndSettle();
      final beforeReplacement = service.requestedSources.length;
      await tapLabel(tester, 'Change photo');
      expect(service.requestedSources.length, beforeReplacement + 1);
      expect(tester.takeException(), isNull);
      final imageWidget = tester.widget<Image>(
        find.descendant(
          of: find.byType(ReceiptPhoto),
          matching: find.byType(Image),
        ),
      );
      expect(imageWidget.fit, BoxFit.contain);
    });
  }

  for (final (fileName, width, height) in [
    ('receipt_demo.png', 900, 1350),
    ('receipt_assignment.png', 900, 1350),
    ('receipt_assignment_total_cropped.png', 900, 760),
    ('receipt_landscape.png', 1400, 800),
    ('receipt_long.png', 540, 2200),
  ]) {
    testWidgets(
      '$fileName decodes and fits entirely in Preview and the viewer',
      (tester) async {
        final file = File('test/fixtures/$fileName').absolute;
        service.onPick = (_) async => ReceiptImage(
          file: XFile(file.path),
          source: ReceiptImageSource.gallery,
          pixelWidth: width,
          pixelHeight: height,
        );
        await pumpApp(tester);
        await tester.runAsync(() async {
          await precacheImage(
            FileImage(file),
            tester.element(find.byType(HomeScreen)),
          );
        });
        await tapLabel(tester, 'Choose from gallery');
        final previewRawImage = tester.widget<RawImage>(
          find.descendant(
            of: find.byType(ReceiptPhoto),
            matching: find.byType(RawImage),
          ),
        );
        expect(previewRawImage.image!.width, width);
        expect(previewRawImage.image!.height, height);
        expect(previewRawImage.fit, BoxFit.contain);
        await tester.tap(find.bySemanticsLabel('Enlarge receipt image'));
        await tester.pumpAndSettle();
        expect(find.byType(ReceiptImageViewer), findsOneWidget);
        final viewerImage = tester.widget<RawImage>(
          find.descendant(
            of: find.byType(ReceiptImageViewer),
            matching: find.byType(RawImage),
          ),
        );
        expect(viewerImage.fit, BoxFit.contain);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
