import 'package:flutter_test/flutter_test.dart';
import 'package:receiptify/core/validation/receipt_validation.dart';
import 'package:receiptify/models/receipt_data.dart';
import 'package:receiptify/services/mock_receipt_fixtures.dart';

void main() {
  test('Calendar dates are strict, including leap years and century rules', () {
    for (final date in [
      '2026-02-30',
      '2025-02-29',
      '1900-02-29',
      '0000-01-01',
      '2026-13-01',
      '2026-11-31',
      '26-1-1',
      '2026-1-01',
      'garbage',
    ]) {
      expect(ReceiptValidation.parseDate(date), isNull, reason: date);
    }
    for (final date in [
      '0001-01-01',
      '2000-02-29',
      '2024-02-29',
      '9999-12-31',
    ]) {
      expect(
        ReceiptValidation.formatDate(ReceiptValidation.parseDate(date)!),
        date,
      );
    }
  });

  test('Totals preserve exact decimals and support zero without rounding', () {
    for (final pair in {
      '0': '0.00',
      '7': '7.00',
      '7.4': '7.40',
      '7.40': '7.40',
      '0007.4': '7.40',
      ' 12.99 ': '12.99',
      '999999999999999999999.99': '999999999999999999999.99',
    }.entries) {
      expect(ReceiptValidation.formatTotal(pair.key), pair.value);
    }
    for (final value in [
      '-1',
      '-0',
      'NaN',
      'Infinity',
      '1e3',
      '1,000',
      '7..4',
      '7.401',
      '7.',
      '.5',
      '+7',
      '',
    ]) {
      expect(ReceiptValidation.formatTotal(value), isNull, reason: value);
      expect(ReceiptValidation.error(ReceiptField.total, value), isNotNull);
    }
  });

  test('Three-letter currency formats normalize without assuming MYR', () {
    for (final code in [
      'myr',
      'USD',
      'SGD',
      'EUR',
      'GBP',
      'IDR',
      'THB',
      'jpy',
    ]) {
      expect(ReceiptValidation.error(ReceiptField.currency, code), isNull);
      expect(
        ReceiptValidation.normalize(ReceiptField.currency, code),
        code.toUpperCase(),
      );
    }
    for (final code in ['', 'US', 'MYRR', 'M1R', r'US$', '€UR', 'M Y']) {
      expect(ReceiptValidation.error(ReceiptField.currency, code), isNotNull);
    }
    expect(
      ReceiptValidation.initialValues(
        MockReceiptFixtures.allUnreadable,
      )[ReceiptField.currency],
      '',
    );
  });

  test('Every field rejects whitespace-only values; names and receipt strings are preserved', () {
    for (final field in ReceiptField.values) {
      expect(ReceiptValidation.error(field, '  \t '), isNotNull);
    }
    expect(
      ReceiptValidation.normalize(
        ReceiptField.merchant,
        "  O'Neil & Sons (KL) Sdn. Bhd.  ",
      ),
      "O'Neil & Sons (KL) Sdn. Bhd.",
    );
    expect(
      ReceiptValidation.normalize(
        ReceiptField.receiptNumber,
        '  0001 / KL-2026 A  ',
      ),
      '0001 / KL-2026 A',
    );
    expect(
      ReceiptValidation.error(ReceiptField.receiptNumber, '0001 / KL-2026 A'),
      isNull,
    );
  });

  test(
    'Unreadable metadata overrides conflicting values and remains immutable',
    () {
      final source = <ReceiptField>{ReceiptField.merchant};
      final extraction = ExtractedReceipt(
        merchant: 'Unreliable',
        unreadableFields: source,
      );
      source.clear();
      expect(
        ReceiptValidation.initialValues(extraction)[ReceiptField.merchant],
        '',
      );
      expect(extraction.merchant, 'Unreliable');
      expect(() => extraction.unreadableFields.clear(), throwsUnsupportedError);
    },
  );
}
