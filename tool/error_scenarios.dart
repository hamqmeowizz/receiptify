// Development only. Normal main.dart has no debug controls and still succeeds.
// flutter run -t tool/error_scenarios.dart --dart-define=RECEIPTIFY_ERROR=connection
// First extraction fails; a retry succeeds unless RECEIPTIFY_REPEAT_ERROR=true.
import 'package:flutter/material.dart';
import 'package:receiptify/app.dart';
import 'package:receiptify/models/receipt_image.dart';
import 'package:receiptify/models/receipt_processing_failure.dart';
import 'package:receiptify/services/connection_test_service.dart';
import 'package:receiptify/services/receipt_processing_service.dart';

void main() {
  const scenario = String.fromEnvironment(
    'RECEIPTIFY_ERROR',
    defaultValue: 'connection',
  );
  const connectionScenario = String.fromEnvironment(
    'RECEIPTIFY_CONNECTION_TEST',
    defaultValue: 'success',
  );
  final failure = switch (scenario) {
    'connection' => ReceiptProcessingFailure.connection,
    'timeout' => ReceiptProcessingFailure.timeout,
    'authentication' => ReceiptProcessingFailure.authentication,
    'unreadable' => ReceiptProcessingFailure.invalidResponse,
    'success' => null,
    _ => throw ArgumentError(
      'Choose connection, timeout, authentication, unreadable or success.',
    ),
  };
  final connectionOutcome = switch (connectionScenario) {
    'failure' => ConnectionTestResult.connectionFailure,
    'timeout' => ConnectionTestResult.timeout,
    'authentication' => ConnectionTestResult.authenticationFailure,
    _ => ConnectionTestResult.success,
  };
  runApp(
    ReceiptifyApp(
      processingService: _ScenarioService(failure),
      connectionTestService: MockConnectionTestService(
        outcome: connectionOutcome,
      ),
    ),
  );
}

class _ScenarioService implements ReceiptProcessingService {
  _ScenarioService(this.failure);

  final ReceiptProcessingFailure? failure;
  int _attempt = 0;

  @override
  ReceiptProcessingOperation start(ReceiptImage image) {
    const repeat = bool.fromEnvironment('RECEIPTIFY_REPEAT_ERROR');
    final current = _attempt++ == 0 || repeat ? failure : null;
    return MockReceiptProcessingService(failure: current).start(image);
  }
}
