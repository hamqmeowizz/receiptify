// Development entry point only; the normal app always uses scenario A.
// flutter run -t tool/review_scenarios.dart --dart-define=RECEIPTIFY_MOCK_SCENARIO=B
import 'package:flutter/material.dart';
import 'package:receiptify/app.dart';
import 'package:receiptify/services/mock_receipt_fixtures.dart';
import 'package:receiptify/services/receipt_processing_service.dart';

void main() {
  const scenario = String.fromEnvironment(
    'RECEIPTIFY_MOCK_SCENARIO',
    defaultValue: 'A',
  );
  final receipt = switch (scenario) {
    'B' => MockReceiptFixtures.missingTotal,
    'C' => MockReceiptFixtures.complete,
    'D' => MockReceiptFixtures.multipleMissing,
    'E' => MockReceiptFixtures.allUnreadable,
    _ => MockReceiptFixtures.missingReceiptNumber,
  };
  runApp(
    ReceiptifyApp(
      processingService: MockReceiptProcessingService(receipt: receipt),
    ),
  );
}
