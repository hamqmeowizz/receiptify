import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:receiptify/models/receipt_image.dart';
import 'package:receiptify/models/receipt_processing_failure.dart';
import 'package:receiptify/screens/errors/processing_error_screen.dart';
import 'package:receiptify/screens/home/home_screen.dart';
import 'package:receiptify/screens/preview/preview_screen.dart';
import 'package:receiptify/screens/review/review_details_screen.dart';
import 'package:receiptify/screens/splash/splash_screen.dart';
import 'package:receiptify/screens/summary/summary_screen.dart';
import 'package:receiptify/services/connection_test_service.dart';
import 'package:receiptify/services/mock_receipt_scenarios.dart';
import 'package:receiptify/services/receipt_processing_service.dart';
import 'package:receiptify/widgets/neo_button.dart';
import 'package:receiptify/widgets/receipt_photo.dart';
import 'package:receiptify/widgets/receipt_summary_card.dart';

import 'support/phase8_harness.dart';

void main() {
  setUpAll(loadPhase8Fonts);
  late Phase8Harness app;
  setUp(() => app = Phase8Harness());

  Future<void> confirm(WidgetTester tester) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await app.tap(tester, 'Confirm details');
    expect(find.byType(SummaryScreen), findsOneWidget);
  }

  Future<void> start(
    WidgetTester tester,
    ReceiptProcessingOutcome outcome, {
    String source = 'Choose from gallery',
  }) async {
    await app.tap(tester, source);
    await app.extract(tester);
    app.processing.operations.last.completeOutcome(outcome);
    await tester.pumpAndSettle();
  }

  for (final (scenario, source, key) in [
    ('A', 'Take photo', 'supermarket'),
    ('B', 'Choose from gallery', 'restaurant'),
  ]) {
    testWidgets(
      'Scenario $scenario: connected Splash to $source to Summary and existing Home',
      (tester) async {
        await app.pump(tester, settleStartup: false);
        expect(find.byType(SplashScreen), findsOneWidget);
        await tester.pumpAndSettle();
        final home = tester.state(find.byType(HomeScreen));
        await start(
          tester,
          MockReceiptScenarios.outcomes[key]!,
          source: source,
        );
        final session = tester
            .widget<ReviewDetailsScreen>(find.byType(ReviewDetailsScreen))
            .session;
        await confirm(tester);
        expect(
          tester
              .widget<ReceiptSummaryCard>(find.byType(ReceiptSummaryCard))
              .receipt,
          same(session.confirmed),
        );
        await app.tap(tester, 'Scan another receipt');
        expect(tester.state(find.byType(HomeScreen)), same(home));
        expect(session.confirmed, isNull);
        expect(find.byType(SplashScreen), findsNothing);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(PreviewScreen, skipOffstage: false), findsNothing);
      },
    );
  }

  for (final (key, label, correction) in [
    ('missing_number', 'Receipt number', 'CPS-1024'),
    ('missing_total', 'Total', '7.40'),
    ('missing_merchant', 'Merchant', 'Kedai Reka Melati (Fictional)'),
    ('missing_date', 'Date', '2026-11-23'),
  ]) {
    testWidgets(
      'Scenario C: $key remains missing until corrected, then confirms',
      (tester) async {
        await app.pump(tester);
        await start(tester, MockReceiptScenarios.outcomes[key]!);
        expect(app.value(tester, label), '');
        expect(find.text('1 field needs review'), findsOneWidget);
        await app.tap(tester, 'Confirm details');
        expect(find.byType(SummaryScreen), findsNothing);
        await app.edit(tester, label, correction);
        await confirm(tester);
        expect(find.textContaining(correction), findsWidgets);
        expect(find.text('1 field needs review'), findsNothing);
      },
    );
  }

  testWidgets(
    'Scenario D: edits survive Summary Back and reconfirmation replaces values',
    (tester) async {
      await app.pump(tester);
      await start(tester, MockReceiptScenarios.outcomes['restaurant']!);
      await app.edit(tester, 'Total', '45.2');
      await confirm(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(app.value(tester, 'Total'), '45.20');
      await app.edit(tester, 'Merchant', 'Dapur Reka Dua (Fictional)');
      await app.edit(tester, 'Receipt number', '0007/KL-A');
      await confirm(tester);
      expect(find.text('MYR 45.20'), findsOneWidget);
      expect(find.text('0007/KL-A'), findsOneWidget);
      expect(find.byType(SummaryScreen, skipOffstage: false), findsOneWidget);
    },
  );

  for (final (scenario, failure) in [
    ('E', ReceiptProcessingFailure.connection),
    ('F', ReceiptProcessingFailure.authentication),
  ]) {
    testWidgets(
      'Scenario $scenario: Settings correction/check and retry complete the same receipt',
      (tester) async {
        await app.pump(tester);
        await app.error(tester, failure);
        final image = app.processing.images.single;
        await app.tap(tester, 'Open settings');
        await app.validSettings(tester);
        if (scenario == 'F') {
          await app.edit(tester, 'API token', 'demo-phase9-updated');
        }
        await app.tap(tester, 'Test connection');
        app.connection.operations.last.complete(ConnectionTestResult.success);
        await tester.pumpAndSettle();
        await app.tap(tester, 'Save settings');
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await app.tap(tester, 'Retry');
        expect(app.processing.images.last, same(image));
        app.processing.operations.last.completeOutcome(
          MockReceiptScenarios.outcomes['restaurant']!,
        );
        await tester.pumpAndSettle();
        await confirm(tester);
        await app.tap(tester, 'Scan another receipt');
        expect(
          app.settings.value.apiToken,
          scenario == 'F' ? 'demo-phase9-updated' : 'demo-receiptify-token',
        );
      },
    );
  }

  testWidgets(
    'Scenario G: unreadable retry, replacement cancellation and replacement keep one Preview',
    (tester) async {
      await app.pump(tester);
      await app.error(tester, ReceiptProcessingFailure.invalidResponse);
      final original = app.processing.images.single;
      await app.tap(tester, 'Try again');
      app.processing.operations.last.completeFailure(
        ReceiptProcessingFailure.invalidResponse,
      );
      await tester.pumpAndSettle();
      app.images.onPick = (_) async => null;
      await app.tap(tester, 'Change photo');
      expect(
        tester.widget<ReceiptPhoto>(find.byType(ReceiptPhoto)).image,
        same(original),
      );
      final next = app.image(ReceiptImageSource.gallery);
      app.images.onPick = (_) async => next;
      await app.tap(tester, 'Change photo');
      await app.extract(tester);
      expect(app.processing.images.last, same(next));
      app.processing.operations.last.completeOutcome(
        MockReceiptScenarios.outcomes['supermarket']!,
      );
      await tester.pumpAndSettle();
      await confirm(tester);
      expect(find.byType(PreviewScreen, skipOffstage: false), findsOneWidget);
    },
  );

  testWidgets(
    'Scenario H: cancelled picker and processing do not navigate on late failure',
    (tester) async {
      await app.pump(tester);
      app.images.onPick = (_) async => null;
      await app.preview(tester);
      expect(find.byType(HomeScreen), findsOneWidget);
      app.images.onPick = (source) async => app.image(source);
      app.processing.ignoreCancellation = true;
      await app.preview(tester);
      await app.extract(tester);
      final old = app.processing.operations.single;
      await app.tap(tester, 'Cancel');
      await app.extract(tester);
      old.completeFailure(ReceiptProcessingFailure.authentication);
      await tester.pumpAndSettle();
      expect(find.byType(ProcessingErrorScreen), findsNothing);
      app.processing.operations.last.completeOutcome(
        MockReceiptScenarios.outcomes['restaurant']!,
      );
      await tester.pumpAndSettle();
      await confirm(tester);
    },
  );

  testWidgets(
    'Scenario I: consecutive scans clear corrected data and use distinct source images',
    (tester) async {
      await app.pump(tester);
      ReceiptImage? previousImage;
      for (final key in ['supermarket', 'restaurant', 'long']) {
        await start(tester, MockReceiptScenarios.outcomes[key]!);
        final session = tester
            .widget<ReviewDetailsScreen>(find.byType(ReviewDetailsScreen))
            .session;
        expect(session.image, isNot(same(previousImage)));
        previousImage = session.image;
        expect(session.confirmed, isNull);
        expect(
          app.value(tester, 'Merchant'),
          MockReceiptScenarios.outcomes[key]!.receipt!.merchant,
        );
        await confirm(tester);
        await app.tap(tester, 'Scan another receipt');
        expect(session.confirmed, isNull);
        expect(
          find.byType(ReviewDetailsScreen, skipOffstage: false),
          findsNothing,
        );
      }
    },
  );

  testWidgets(
    'Scenario J: invalid settings, masking, discard, save and session feedback remain connected',
    (tester) async {
      await app.pump(tester);
      await app.openSettings(tester);
      await app.tap(tester, 'Save settings');
      expect(find.text('Enter a service URL.'), findsOneWidget);
      await app.validSettings(tester);
      expect(
        tester.widget<TextField>(app.input('API token')).obscureText,
        isTrue,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await app.tap(tester, 'Keep editing');
      await app.tap(tester, 'Test connection');
      app.connection.operations.last.complete(ConnectionTestResult.success);
      await tester.pumpAndSettle();
      expect(find.text('Simulated connection successful.'), findsOneWidget);
      await app.tap(tester, 'Save settings');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await app.openSettings(tester);
      expect(app.value(tester, 'API token'), 'demo-receiptify-token');
    },
  );

  for (final failure in ReceiptProcessingFailure.values) {
    testWidgets(
      '360x640 $failure shows its full essential explanation before actions',
      (tester) async {
        await app.pump(tester, size: const Size(360, 640));
        await app.error(tester, failure);
        final message = tester.getRect(
          find.byKey(const ValueKey('error-explanation')),
        );
        final action = tester.getRect(find.byType(PrimaryButton));
        expect(message.top, greaterThanOrEqualTo(24));
        expect(message.bottom, lessThanOrEqualTo(616));
        expect(message.bottom, lessThan(action.top));
        expect(
          find.byKey(const ValueKey('authentication-lock')),
          failure == ReceiptProcessingFailure.authentication
              ? findsOneWidget
              : findsNothing,
        );
        await tester.ensureVisible(find.byType(SecondaryButton));
        await tester.pumpAndSettle();
        expect(
          tester.getRect(find.byType(SecondaryButton)).bottom,
          lessThanOrEqualTo(616),
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'Dedicated PNGs decode with transparency and preserve supplied bytes',
    (tester) async {
      await tester.runAsync(() async {
        for (final stem in ['confused', 'offline']) {
          final bytes = await File('assets/images/mascot_$stem.png')
              .readAsBytes();
          // Handover omits the verified duplicate originals. The working
          // project retains them and continues checking byte equality.
          final original = File('assets/images/moscot_$stem.png');
          if (await original.exists()) {
            expect(bytes, await original.readAsBytes());
          }
          final codec = await ui.instantiateImageCodec(bytes);
          final frame = await codec.getNextFrame();
          final pixels = await frame.image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          );
          expect(pixels!.getUint8(3), 0);
          frame.image.dispose();
          codec.dispose();
        }
      });
    },
  );

  testWidgets(
    'Named mock sequence supports every fictional receipt and invalid response without reading a file',
    (tester) async {
      final keys = MockReceiptScenarios.outcomes.keys.toList();
      final service = SequenceMockReceiptService(
        scenarios: keys,
        duration: const Duration(milliseconds: 1),
      );
      final image = app.image(ReceiptImageSource.gallery);
      for (final key in keys) {
        final operation = service.start(image);
        await tester.pump(const Duration(milliseconds: 1));
        final result = await operation.result;
        expect(
          result.receipt,
          same(MockReceiptScenarios.outcomes[key]!.receipt),
        );
        expect(result.failure, MockReceiptScenarios.outcomes[key]!.failure);
        expect(result.isMock, isTrue);
      }
      expect(
        () => SequenceMockReceiptService(scenarios: ['unknown']),
        throwsArgumentError,
      );
    },
  );
}
