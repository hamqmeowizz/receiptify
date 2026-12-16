import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:receiptify/core/validation/service_settings_validation.dart';
import 'package:receiptify/models/receipt_image.dart';
import 'package:receiptify/models/receipt_processing_failure.dart';
import 'package:receiptify/models/service_settings.dart';
import 'package:receiptify/services/connection_test_service.dart';
import 'package:receiptify/services/receipt_processing_service.dart';

void main() {
  test(
    'Service URLs require a full HTTP(S) base address without credentials',
    () {
      for (final url in [
        'https://example.invalid',
        'http://localhost:11434',
        'http://10.0.2.2:8080/api/v1/',
        'https://[::1]:443/service',
        ' HTTPS://example.invalid/ ',
      ]) {
        expect(ServiceSettingsValidation.urlError(url), isNull, reason: url);
      }
      for (final url in [
        '',
        ' ',
        'example.invalid',
        'ftp://example.invalid',
        'http://',
        'https://bad host',
        'https://example.invalid:bad',
        'https://example.invalid:0',
        'https://example.invalid:65536',
        'https://bad..host',
        'https://user:demo@example.invalid',
        'https://example.invalid?token=demo',
        'https://example.invalid/#fragment',
      ]) {
        expect(ServiceSettingsValidation.urlError(url), isNotNull, reason: url);
      }
    },
  );

  test('Tokens are required, unrestricted in length, and redacted in model diagnostics', () {
    expect(ServiceSettingsValidation.tokenError(' \t '), isNotNull);
    final token = 'demo-${List.filled(100, 'long_dummy_token_').join()}';
    expect(ServiceSettingsValidation.tokenError(token), isNull);
    final settings = ServiceSettings(
      serviceUrl: 'https://example.invalid',
      apiToken: token,
    );
    expect(settings.toString(), 'ServiceSettings([redacted])');
    expect(settings.toString(), isNot(contains(token)));
    final store = ServiceSettingsStore()..value = settings;
    store.clear();
    expect(store.value.serviceUrl, '');
    expect(store.value.apiToken, '');
  });

  for (final outcome in ConnectionTestResult.values) {
    testWidgets(
      'Mock connection result $outcome is injectable and cancellation removes the timer',
      (tester) async {
        const settings = ServiceSettings(
          serviceUrl: 'https://example.invalid',
          apiToken: 'demo-token',
        );
        final service = MockConnectionTestService(
          duration: const Duration(milliseconds: 20),
          outcome: outcome,
        );
        final first = service.start(settings);
        first.cancel();
        await tester.pump();
        expect(await first.result, ConnectionTestResult.cancelled);
        final next = service.start(settings);
        await tester.pump(const Duration(milliseconds: 20));
        expect(await next.result, outcome);
        expect(settings.apiToken, 'demo-token');
      },
    );
  }

  for (final failure in ReceiptProcessingFailure.values) {
    testWidgets(
      'Processing failure $failure is typed, simulated and independently cancellable',
      (tester) async {
        final image = ReceiptImage(
          file: XFile('unread-original.png'),
          source: ReceiptImageSource.gallery,
          pixelWidth: 900,
          pixelHeight: 1350,
        );
        final service = MockReceiptProcessingService(
          duration: const Duration(milliseconds: 10),
          failure: failure,
        );
        final operation = service.start(image);
        await tester.pump(const Duration(milliseconds: 10));
        final outcome = await operation.result;
        expect(outcome.status, ProcessingResult.failed);
        expect(outcome.failure, failure);
        expect(outcome.receipt, isNull);
        expect(outcome.isMock, isTrue);
        final cancelled = service.start(image)..cancel();
        await tester.pump();
        expect((await cancelled.result).status, ProcessingResult.cancelled);
      },
    );
  }
}
