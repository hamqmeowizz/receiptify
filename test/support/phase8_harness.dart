import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:receiptify/app.dart';
import 'package:receiptify/core/constants/app_assets.dart';
import 'package:receiptify/models/receipt_image.dart';
import 'package:receiptify/models/receipt_processing_failure.dart';
import 'package:receiptify/models/service_settings.dart';
import 'package:receiptify/screens/review/review_details_screen.dart';
import 'package:receiptify/widgets/receipt_form_field.dart';

import 'controlled_connection_service.dart';
import 'controlled_processing_service.dart';
import 'fake_receipt_image_service.dart';

Future<void> loadPhase8Fonts() async {
  final headings = FontLoader('ArchivoBlack')
    ..addFont(rootBundle.load('assets/fonts/ArchivoBlack-Regular.ttf'));
  final body = FontLoader('DMSans')
    ..addFont(rootBundle.load('assets/fonts/DMSans-Variable.ttf'));
  await Future.wait([headings.load(), body.load()]);
}

class Phase8Harness {
  Phase8Harness() {
    images.onPick = (source) async => image(source);
  }

  final fixture = File('test/fixtures/receipt_assignment.png').absolute;
  final images = FakeReceiptImageService();
  final processing = ControlledProcessingService();
  final connection = ControlledConnectionService();
  final settings = ServiceSettingsStore();

  ReceiptImage image(ReceiptImageSource source) => ReceiptImage(
    file: XFile(fixture.path),
    source: source,
    pixelWidth: 900,
    pixelHeight: 1350,
  );

  Future<void> pump(
    WidgetTester tester, {
    Size size = const Size(393, 852),
    double textScale = 1,
    bool settleStartup = true,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(() {
      tester.view.resetDevicePixelRatio();
      tester.view.resetPhysicalSize();
      tester.view.resetPadding();
      tester.view.resetViewInsets();
      tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    await tester.runAsync(() async {
      final context = tester.element(find.byType(MaterialApp));
      for (final asset in [
        AppAssets.runningMascot,
        AppAssets.scanningMascot,
        AppAssets.successMascot,
        AppAssets.offlineMascot,
        AppAssets.confusedMascot,
      ]) {
        if (context.mounted) await precacheImage(AssetImage(asset), context);
      }
      if (context.mounted) await precacheImage(FileImage(fixture), context);
    });
    await tester.pumpWidget(
      ReceiptifyApp(
        key: const ValueKey('phase8-app'),
        imageService: images,
        processingService: processing,
        settingsStore: settings,
        connectionTestService: connection,
      ),
    );
    if (settleStartup) await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  Finder input(String label) => find.descendant(
    of: find.byWidgetPredicate(
      (w) => w is ReceiptFormField && w.label == label,
    ),
    matching: find.byType(TextField),
  );
  String value(WidgetTester tester, String label) =>
      tester.widget<TextField>(input(label)).controller!.text;

  Future<void> edit(WidgetTester tester, String label, String text) async {
    await tester.ensureVisible(input(label));
    await tester.enterText(input(label), text);
    await tester.pumpAndSettle();
  }

  Future<void> openSettings(WidgetTester tester) async {
    await tester.ensureVisible(find.byTooltip('Settings'));
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
  }

  Future<void> validSettings(WidgetTester tester) async {
    await edit(tester, 'Service URL', 'https://example.invalid/api');
    await edit(tester, 'API token', 'demo-receiptify-token');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
  }

  Future<void> preview(WidgetTester tester) =>
      tap(tester, 'Choose from gallery');
  Future<void> extract(WidgetTester tester) => tap(tester, 'Extract details');

  Future<void> error(
    WidgetTester tester,
    ReceiptProcessingFailure failure,
  ) async {
    await preview(tester);
    await extract(tester);
    processing.operations.last.completeFailure(failure);
    await tester.pumpAndSettle();
  }

  Future<void> finishReceipt(WidgetTester tester) async {
    await preview(tester);
    await extract(tester);
    processing.operations.last.complete();
    await tester.pumpAndSettle();
    expect(find.byType(ReviewDetailsScreen), findsOneWidget);
    await edit(tester, 'Receipt number', 'CPS-1024');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tap(tester, 'Confirm details');
    await tap(tester, 'Scan another receipt');
  }
}
