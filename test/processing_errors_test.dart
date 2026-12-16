import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:receiptify/core/constants/app_assets.dart';
import 'package:receiptify/models/receipt_image.dart';
import 'package:receiptify/models/receipt_processing_failure.dart';
import 'package:receiptify/screens/errors/processing_error_screen.dart';
import 'package:receiptify/screens/preview/preview_screen.dart';
import 'package:receiptify/screens/processing/processing_screen.dart';
import 'package:receiptify/screens/review/review_details_screen.dart';
import 'package:receiptify/screens/settings/settings_screen.dart';
import 'package:receiptify/services/mock_receipt_fixtures.dart';
import 'package:receiptify/services/receipt_processing_service.dart';
import 'package:receiptify/widgets/neo_button.dart';
import 'package:receiptify/widgets/receipt_photo.dart';

import 'support/phase8_harness.dart';

void main() {
  setUpAll(loadPhase8Fonts);
  late Phase8Harness app;
  setUp(() => app = Phase8Harness());

  for (final failure in ReceiptProcessingFailure.values) {
    testWidgets(
      '$failure shows a single branded error; retry uses the exact image and cancellation restores Preview',
      (tester) async {
        await app.pump(tester);
        await app.preview(tester);
        final previewState = tester.state(find.byType(PreviewScreen));
        final image = tester
            .widget<ReceiptPhoto>(find.byType(ReceiptPhoto))
            .image;
        await app.extract(tester);
        app.processing.operations.last.completeFailure(failure);
        await tester.pumpAndSettle();
        final screen = tester.widget<ProcessingErrorScreen>(
          find.byType(ProcessingErrorScreen),
        );
        expect(screen.image, same(image));
        expect(screen.failure, failure);
        expect(
          find.byType(ProcessingErrorScreen, skipOffstage: false),
          findsOneWidget,
        );
        expect(
          find.byType(ProcessingScreen, skipOffstage: false),
          findsNothing,
        );
        expect(find.text('Simulated error'), findsOneWidget);
        final expectedTitle =
            failure == ReceiptProcessingFailure.invalidResponse
            ? "Couldn't read receipt"
            : failure == ReceiptProcessingFailure.authentication
            ? 'Access denied'
            : "Can't reach server";
        expect(find.text(expectedTitle), findsOneWidget);
        if (failure == ReceiptProcessingFailure.timeout) {
          expect(find.textContaining('timed out'), findsOneWidget);
        }
        final retryLabel = failure == ReceiptProcessingFailure.invalidResponse
            ? 'Try again'
            : 'Retry';
        final retry = tester
            .widget<NeoPressable>(
              find.ancestor(
                of: find.text(retryLabel),
                matching: find.byType(NeoPressable),
              ),
            )
            .onPressed!;
        retry();
        retry();
        retry();
        await tester.pumpAndSettle();
        expect(app.processing.operations.length, 2);
        expect(app.processing.images.last, same(image));
        expect(
          find.byType(ProcessingErrorScreen, skipOffstage: false),
          findsNothing,
        );
        await app.tap(tester, 'Cancel');
        expect(tester.state(find.byType(PreviewScreen)), same(previewState));
        expect(
          tester.widget<ReceiptPhoto>(find.byType(ReceiptPhoto)).image,
          same(image),
        );
        expect(find.byType(ReviewDetailsScreen), findsNothing);
        expect(find.byType(SnackBar), findsNothing);
        await tester.runAsync(
          () async =>
              expect(await image.readBytes(), await app.fixture.readAsBytes()),
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final system in [false, true]) {
    testWidgets(
      '${system ? 'Android' : 'Header'} Back from an error returns to Preview without another request',
      (tester) async {
        await app.pump(tester);
        await app.error(tester, ReceiptProcessingFailure.invalidResponse);
        final image = tester
            .widget<ProcessingErrorScreen>(find.byType(ProcessingErrorScreen))
            .image;
        if (system) {
          await tester.binding.handlePopRoute();
        } else {
          await tester.ensureVisible(find.byTooltip('Back to Preview'));
          await tester.tap(find.byTooltip('Back to Preview'));
        }
        await tester.pumpAndSettle();
        expect(find.byType(PreviewScreen), findsOneWidget);
        expect(
          tester.widget<ReceiptPhoto>(find.byType(ReceiptPhoto)).image,
          same(image),
        );
        expect(app.processing.operations.length, 1);
      },
    );
  }

  for (final failure in [
    ReceiptProcessingFailure.connection,
    ReceiptProcessingFailure.authentication,
  ]) {
    testWidgets(
      '$failure opens session Settings and returns to the same error and receipt',
      (tester) async {
        await app.pump(tester);
        await app.error(tester, failure);
        final errorState = tester.state(find.byType(ProcessingErrorScreen));
        final image = tester
            .widget<ProcessingErrorScreen>(find.byType(ProcessingErrorScreen))
            .image;
        await app.tap(tester, 'Open settings');
        expect(find.byType(SettingsScreen), findsOneWidget);
        await app.validSettings(tester);
        await app.tap(tester, 'Save settings');
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(
          tester.state(find.byType(ProcessingErrorScreen)),
          same(errorState),
        );
        expect(
          tester
              .widget<ProcessingErrorScreen>(find.byType(ProcessingErrorScreen))
              .image,
          same(image),
        );
        expect(app.settings.value.serviceUrl, 'https://example.invalid/api');
        await app.tap(tester, 'Retry');
        expect(app.processing.images.last, same(image));
        app.processing.operations.last.complete();
        await tester.pumpAndSettle();
        expect(find.byType(ReviewDetailsScreen), findsOneWidget);
        expect(
          tester
              .widget<ReviewDetailsScreen>(find.byType(ReviewDetailsScreen))
              .session
              .image,
          same(image),
        );
        expect(
          find.byType(ProcessingErrorScreen, skipOffstage: false),
          findsNothing,
        );
      },
    );
  }

  testWidgets(
    'Cancelling Change photo preserves the current receipt; a replacement updates the existing Preview',
    (tester) async {
      await app.pump(tester);
      await app.error(tester, ReceiptProcessingFailure.invalidResponse);
      final original = tester
          .widget<ProcessingErrorScreen>(find.byType(ProcessingErrorScreen))
          .image;
      final previewState = tester.state(
        find.byType(PreviewScreen, skipOffstage: false),
      );
      app.images.onPick = (_) async => null;
      await app.tap(tester, 'Change photo');
      expect(find.byType(PreviewScreen), findsOneWidget);
      expect(
        tester.widget<ReceiptPhoto>(find.byType(ReceiptPhoto)).image,
        same(original),
      );
      expect(tester.state(find.byType(PreviewScreen)), same(previewState));
      await app.extract(tester);
      app.processing.operations.last.completeFailure(
        ReceiptProcessingFailure.invalidResponse,
      );
      await tester.pumpAndSettle();
      final replacement = app.image(ReceiptImageSource.gallery);
      app.images.onPick = (_) async => replacement;
      await app.tap(tester, 'Change photo');
      expect(tester.state(find.byType(PreviewScreen)), same(previewState));
      expect(
        tester.widget<ReceiptPhoto>(find.byType(ReceiptPhoto)).image,
        same(replacement),
      );
      expect(find.byType(PreviewScreen, skipOffstage: false), findsOneWidget);
      expect(app.images.requestedSources.last, ReceiptImageSource.gallery);
    },
  );

  testWidgets(
    'Repeated failed retries replace errors without stacking them; success still opens Review',
    (tester) async {
      await app.pump(tester);
      await app.error(tester, ReceiptProcessingFailure.connection);
      final original = app.processing.images.single;
      for (var attempt = 0; attempt < 3; attempt++) {
        await app.tap(tester, 'Retry');
        expect(app.processing.images.last, same(original));
        app.processing.operations.last.completeFailure(
          ReceiptProcessingFailure.timeout,
        );
        await tester.pumpAndSettle();
        expect(
          find.byType(ProcessingErrorScreen, skipOffstage: false),
          findsOneWidget,
        );
      }
      await app.tap(tester, 'Retry');
      app.processing.operations.last.complete();
      await tester.pumpAndSettle();
      expect(find.byType(ReviewDetailsScreen), findsOneWidget);
      expect(
        find.byType(ProcessingErrorScreen, skipOffstage: false),
        findsNothing,
      );
    },
  );

  for (final system in [false, true]) {
    testWidgets(
      'Late failure after ${system ? 'Android Back' : 'Cancel'} cannot open an error over an immediate retry',
      (tester) async {
        app.processing.ignoreCancellation = true;
        await app.pump(tester);
        await app.preview(tester);
        await app.extract(tester);
        final old = app.processing.operations.single;
        if (system) {
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
        } else {
          await app.tap(tester, 'Cancel');
        }
        await app.extract(tester);
        old.completeFailure(ReceiptProcessingFailure.authentication);
        await tester.pumpAndSettle();
        expect(find.byType(ProcessingErrorScreen), findsNothing);
        expect(find.byType(ProcessingScreen), findsOneWidget);
        app.processing.operations.last.complete();
        await tester.pumpAndSettle();
        expect(find.byType(ReviewDetailsScreen), findsOneWidget);
        expect(find.byType(ProcessingErrorScreen), findsNothing);
      },
    );
  }

  testWidgets(
    'A failure queued in the same turn as Cancel is invalidated synchronously',
    (tester) async {
      await app.pump(tester);
      await app.preview(tester);
      await app.extract(tester);
      app.processing.operations.single.completeFailure(
        ReceiptProcessingFailure.connection,
      );
      tester
          .widget<SecondaryButton>(
            find.widgetWithText(SecondaryButton, 'Cancel'),
          )
          .onPressed!();
      await tester.pumpAndSettle();
      expect(find.byType(ProcessingErrorScreen), findsNothing);
      expect(find.byType(PreviewScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Valid partial extraction including all unreadable fields still reaches editable Review',
    (tester) async {
      await app.pump(tester);
      await app.preview(tester);
      await app.extract(tester);
      app.processing.operations.last.completeOutcome(
        ReceiptProcessingOutcome.completed(
          MockReceiptFixtures.allUnreadable,
          isMock: true,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ReviewDetailsScreen), findsOneWidget);
      expect(find.text('5 fields need review'), findsOneWidget);
      expect(find.byType(ProcessingErrorScreen), findsNothing);
      expect(app.settings.value.apiToken, '');
    },
  );

  testWidgets(
    'A malformed completed outcome without a receipt safely opens the unreadable-response screen',
    (tester) async {
      await app.pump(tester);
      await app.preview(tester);
      await app.extract(tester);
      app.processing.operations.last.completeOutcome(
        const ReceiptProcessingOutcome.completed(null),
      );
      await tester.pumpAndSettle();
      expect(find.text("Couldn't read receipt"), findsOneWidget);
      expect(find.byType(ReviewDetailsScreen), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  for (final failure in ReceiptProcessingFailure.values) {
    for (final size in [
      const Size(360, 640),
      const Size(393, 852),
      const Size(640, 360),
    ]) {
      testWidgets(
        '$failure keeps messages and actions reachable at $size and 200% text',
        (tester) async {
          await app.pump(tester, size: size, textScale: 2);
          await app.error(tester, failure);
          for (final finder in [
            find.byType(PrimaryButton),
            find.byType(SecondaryButton),
          ]) {
            await tester.ensureVisible(finder);
            await tester.pumpAndSettle();
            final rect = tester.getRect(finder);
            expect(rect.top, greaterThanOrEqualTo(24));
            expect(rect.bottom, lessThanOrEqualTo(size.height - 24));
            expect(rect.height, greaterThanOrEqualTo(48));
          }
          final mascot = tester.widget<Image>(
            find.byKey(const ValueKey('error-mascot')),
          );
          expect(mascot.fit, BoxFit.contain);
          expect([
            AppAssets.offlineMascot,
            AppAssets.confusedMascot,
          ], contains((mascot.image as AssetImage).assetName));
          expect(tester.binding.transientCallbackCount, 0);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets(
    'Subtle error mascot movement stops for reduced motion and disposes without a ticker leak',
    (tester) async {
      await app.pump(tester);
      await app.error(tester, ReceiptProcessingFailure.connection);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: false);
      await tester.pump();
      final transform = find
          .ancestor(
            of: find.byKey(const ValueKey('error-mascot')),
            matching: find.byType(Transform),
          )
          .first;
      final before = tester.widget<Transform>(transform).transform.clone();
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.widget<Transform>(transform).transform, isNot(before));
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      await tester.pumpAndSettle();
      expect(tester.binding.transientCallbackCount, 0);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
