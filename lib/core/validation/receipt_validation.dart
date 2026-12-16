import '../../models/receipt_data.dart';

abstract final class ReceiptValidation {
  static DateTime? parseDate(String input) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(input.trim());
    if (match == null) return null;
    final year = int.parse(match[1]!);
    final month = int.parse(match[2]!);
    final day = int.parse(match[3]!);
    if (year < 1 || month < 1 || month > 12 || day < 1 || day > 31) return null;
    final date = DateTime(year, month, day);
    return date.year == year && date.month == month && date.day == day
        ? date
        : null;
  }

  static String formatDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  static String? formatTotal(String input) {
    final raw = input.trim();
    if (!RegExp(r'^\d+(?:\.\d{1,2})?$').hasMatch(raw)) return null;
    final parts = raw.split('.');
    final whole = parts[0].replaceFirst(RegExp(r'^0+(?=\d)'), '');
    final fraction = (parts.length == 2 ? parts[1] : '').padRight(2, '0');
    return '$whole.$fraction';
  }

  static String? error(ReceiptField field, String input) {
    final value = input.trim();
    if (value.isEmpty) {
      return switch (field) {
        ReceiptField.merchant => 'Enter the merchant name.',
        ReceiptField.date => 'Choose a receipt date.',
        ReceiptField.currency => 'Enter a three-letter currency code.',
        ReceiptField.total => 'Enter the receipt total.',
        ReceiptField.receiptNumber => 'Enter the receipt number.',
      };
    }
    return switch (field) {
      ReceiptField.date when parseDate(value) == null =>
        'Enter a valid date as YYYY-MM-DD.',
      ReceiptField.currency
          when !RegExp(r'^[A-Z]{3}$').hasMatch(value.toUpperCase()) =>
        'Use exactly three letters, such as MYR or USD.',
      ReceiptField.total when value.startsWith('-') =>
        'Enter zero or a positive amount.',
      ReceiptField.total when formatTotal(value) == null =>
        'Use a number with up to two decimal places.',
      _ => null,
    };
  }

  static String normalize(ReceiptField field, String raw) => switch (field) {
    ReceiptField.currency => raw.trim().toUpperCase(),
    ReceiptField.total => formatTotal(raw) ?? raw.trim(),
    _ => raw.trim(),
  };

  static Map<ReceiptField, String> initialValues(ExtractedReceipt receipt) {
    final total = receipt.total?.toString();
    final values = <ReceiptField, String>{
      ReceiptField.merchant: receipt.merchant?.trim() ?? '',
      ReceiptField.date: receipt.date?.trim() ?? '',
      ReceiptField.currency: receipt.currency?.trim().toUpperCase() ?? '',
      ReceiptField.total: total == null ? '' : (formatTotal(total) ?? total),
      ReceiptField.receiptNumber: receipt.receiptNumber?.trim() ?? '',
    };
    for (final field in receipt.unreadableFields) {
      values[field] = '';
    }
    return values;
  }
}
