import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:receiptify/models/service_settings.dart';
import 'package:receiptify/screens/home/home_screen.dart';
import 'package:receiptify/screens/settings/settings_screen.dart';
import 'package:receiptify/services/connection_test_service.dart';
import 'package:receiptify/widgets/neo_button.dart';

import 'support/phase8_harness.dart';

void main() {
  setUpAll(loadPhase8Fonts);
  late Phase8Harness app;
  setUp(() => app = Phase8Harness());

  testWidgets(
    'Home opens one Settings route; empty validation retains both fields and focuses URL',
    (tester) async {
      await app.pump(tester);
      await app.openSettings(tester);
      expect(
        find.text('Simulated checks. Use dummy credentials only.'),
        findsOneWidget,
      );
      await app.tap(tester, 'Save settings');
      expect(find.text('Enter a service URL.'), findsOneWidget);
      expect(find.text('Enter a dummy API token.'), findsOneWidget);
      expect(
        tester.widget<TextField>(app.input('Service URL')).focusNode!.hasFocus,
        isTrue,
      );
      expect(app.settings.value.serviceUrl, '');
      expect(find.byType(SettingsScreen, skipOffstage: false), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
    },
  );

  testWidgets(
    'URL format errors stay inline without echoing URL or token in feedback',
    (tester) async {
      await app.pump(tester);
      await app.openSettings(tester);
      await app.edit(tester, 'Service URL', 'ftp://example.invalid');
      await app.edit(tester, 'API token', 'demo-token');
      await app.tap(tester, 'Test connection');
      expect(
        find.text('Use a full http:// or https:// service URL.'),
        findsOneWidget,
      );
      expect(app.connection.calls, isEmpty);
      expect(app.value(tester, 'API token'), 'demo-token');
    },
  );

  testWidgets(
    'Token is hidden by default, visibility is explicit, and save hides it again',
    (tester) async {
      await app.pump(tester);
      await app.openSettings(tester);
      await app.validSettings(tester);
      expect(
        tester.widget<TextField>(app.input('API token')).obscureText,
        isTrue,
      );
      expect(
        tester.widget<TextField>(app.input('API token')).enableSuggestions,
        isFalse,
      );
      expect(
        tester
            .widget<TextField>(app.input('API token'))
            .enableIMEPersonalizedLearning,
        isFalse,
      );
      await tester.ensureVisible(find.byTooltip('Show API token'));
      await tester.tap(find.byTooltip('Show API token'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(app.input('API token')).obscureText,
        isFalse,
      );
      await tester.tap(find.byTooltip('Hide API token'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(app.input('API token')).obscureText,
        isTrue,
      );
      await app.tap(tester, 'Save settings');
      expect(find.text('Settings saved for this session.'), findsOneWidget);
      expect(tester.testTextInput.isVisible, isFalse);
    },
  );

  testWidgets(
    'Saved settings survive closing Settings, receipt completion and ordinary rebuilds',
    (tester) async {
      await app.pump(tester);
      await app.openSettings(tester);
      await app.validSettings(tester);
      await app.tap(tester, 'Save settings');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await app.finishReceipt(tester);
      await app.openSettings(tester);
      expect(app.value(tester, 'Service URL'), 'https://example.invalid/api');
      expect(app.value(tester, 'API token'), 'demo-receiptify-token');
      final state = tester.state(find.byType(SettingsScreen));
      tester.view.physicalSize = const Size(640, 360);
      await tester.pumpAndSettle();
      expect(tester.state(find.byType(SettingsScreen)), same(state));
      expect(app.value(tester, 'API token'), 'demo-receiptify-token');
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      expect(app.settings.value.apiToken, '');
      expect(tester.takeException(), isNull);
    },
  );

  for (final system in [false, true]) {
    testWidgets(
      '${system ? 'Android' : 'Header'} Back asks only for actual unsaved settings',
      (tester) async {
        await app.pump(tester);
        await app.openSettings(tester);
        await app.validSettings(tester);
        Future<void> back() async {
          if (system) {
            await tester.binding.handlePopRoute();
          } else {
            await tester.ensureVisible(find.byTooltip('Back'));
            await tester.tap(find.byTooltip('Back'));
          }
          await tester.pumpAndSettle();
        }

        await back();
        expect(
          find.text('Your changes to these settings will be lost.'),
          findsOneWidget,
        );
        await app.tap(tester, 'Keep editing');
        expect(app.value(tester, 'API token'), 'demo-receiptify-token');
        await back();
        await app.tap(tester, 'Discard changes');
        expect(find.byType(HomeScreen), findsOneWidget);
        expect(app.settings.value.apiToken, '');
      },
    );
  }

  testWidgets(
    'Visibility changes and semantically equivalent text do not mark saved settings dirty',
    (tester) async {
      app.settings.value = const ServiceSettings(
        serviceUrl: 'https://example.invalid',
        apiToken: 'demo-token',
      );
      await app.pump(tester);
      await app.openSettings(tester);
      await app.edit(tester, 'Service URL', ' https://example.invalid ');
      await tester.ensureVisible(find.byTooltip('Show API token'));
      await tester.tap(find.byTooltip('Show API token'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
    },
  );

  for (final result in [
    ConnectionTestResult.success,
    ConnectionTestResult.connectionFailure,
    ConnectionTestResult.timeout,
    ConnectionTestResult.authenticationFailure,
  ]) {
    testWidgets(
      'Simulated $result has loading feedback, suppresses duplicate tests and never saves implicitly',
      (tester) async {
        await app.pump(tester);
        await app.openSettings(tester);
        await app.validSettings(tester);
        final action = tester
            .widget<SecondaryButton>(
              find.widgetWithText(SecondaryButton, 'Test connection'),
            )
            .onPressed!;
        action();
        action();
        action();
        await tester.pumpAndSettle();
        expect(app.connection.calls.length, 1);
        expect(find.text('Testing connection…'), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(tester.binding.hasScheduledFrame, isFalse);
        app.connection.operations.single.complete(result);
        await tester.pumpAndSettle();
        final message = switch (result) {
          ConnectionTestResult.success => 'Simulated connection successful.',
          ConnectionTestResult.connectionFailure =>
            'Simulated connection failed. Please try again.',
          ConnectionTestResult.timeout =>
            'Simulated connection timed out. Please try again.',
          _ => 'Simulated access denied. Check the dummy token.',
        };
        expect(find.text(message), findsOneWidget);
        expect(app.settings.value.apiToken, '');
      },
    );
  }

  testWidgets(
    'Editing invalidates a pending check; an immediate new test rejects late results',
    (tester) async {
      app.connection.ignoreCancellation = true;
      await app.pump(tester);
      await app.openSettings(tester);
      await app.validSettings(tester);
      await app.tap(tester, 'Test connection');
      final old = app.connection.operations.single;
      await app.edit(tester, 'Service URL', 'https://second.example.invalid');
      expect(old.cancelCalls, 1);
      await app.tap(tester, 'Test connection');
      old.complete(ConnectionTestResult.success);
      await tester.pumpAndSettle();
      expect(find.text('Simulated connection successful.'), findsNothing);
      expect(find.text('Testing connection…'), findsOneWidget);
      app.connection.operations.last.complete(ConnectionTestResult.timeout);
      await tester.pumpAndSettle();
      expect(
        find.text('Simulated connection timed out. Please try again.'),
        findsOneWidget,
      );
      expect(app.connection.calls.length, 2);
    },
  );

  testWidgets(
    'Leaving cancels a connection check and late completion cannot update or navigate',
    (tester) async {
      app.connection.ignoreCancellation = true;
      await app.pump(tester);
      await app.openSettings(tester);
      await app.validSettings(tester);
      await app.tap(tester, 'Test connection');
      final operation = app.connection.operations.single;
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(operation.cancelCalls, 1);
      await app.tap(tester, 'Discard changes');
      operation.complete(ConnectionTestResult.success);
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('Simulated connection successful.'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Connection service exceptions produce a safe failure and allow retry',
    (tester) async {
      app.connection.throwOnStart = true;
      await app.pump(tester);
      await app.openSettings(tester);
      await app.validSettings(tester);
      await app.tap(tester, 'Test connection');
      expect(
        find.text('Simulated connection failed. Please try again.'),
        findsOneWidget,
      );
      app.connection.throwOnStart = false;
      await app.tap(tester, 'Test connection');
      app.connection.operations.last.complete(ConnectionTestResult.success);
      await tester.pumpAndSettle();
      expect(find.text('Simulated connection successful.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final size in [
    const Size(360, 640),
    const Size(393, 852),
    const Size(640, 360),
  ]) {
    testWidgets(
      'Long URL and token remain editable with keyboard and 200% text at $size',
      (tester) async {
        await app.pump(tester, size: size, textScale: 2);
        await app.openSettings(tester);
        final url =
            'https://example.invalid/${List.filled(40, 'long-path/').join()}';
        final token = 'demo-${List.filled(60, 'long_dummy_token').join()}';
        await app.edit(tester, 'Service URL', url);
        await app.edit(tester, 'API token', token);
        tester.view.viewInsets = FakeViewPadding(bottom: size.height * 0.4);
        await tester.pumpAndSettle();
        await tester.ensureVisible(app.input('API token'));
        await tester.pumpAndSettle();
        expect(
          tester.getRect(app.input('API token')).bottom,
          lessThanOrEqualTo(size.height * 0.6),
        );
        expect(app.value(tester, 'API token'), token);
        tester.view.resetViewInsets();
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await app.tap(tester, 'Save settings');
        expect(app.settings.value.serviceUrl, url);
        expect(app.settings.value.apiToken, token);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
        expect(tester.binding.transientCallbackCount, 0);
      },
    );
  }
}
