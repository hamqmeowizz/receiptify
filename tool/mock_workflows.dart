// Developer-only entry point. No selectors are added to the normal app.
// --dart-define=RECEIPTIFY_RECEIPTS=connection,restaurant,missing_total,supermarket
import 'package:flutter/material.dart';
import 'package:receiptify/app.dart';
import 'package:receiptify/services/mock_receipt_scenarios.dart';

void main() {
  const sequence = String.fromEnvironment(
    'RECEIPTIFY_RECEIPTS',
    defaultValue: 'supermarket,restaurant,missing_number,missing_total,missing_merchant,missing_date,long,invalid',
  );
  runApp(
    ReceiptifyApp(
      processingService: SequenceMockReceiptService(
        scenarios: sequence.split(',').map((s) => s.trim()).toList(),
      ),
    ),
  );
}
