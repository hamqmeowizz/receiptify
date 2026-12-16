import 'receipt_image.dart';

enum ReceiptField { merchant, date, currency, total, receiptNumber }

/// Original extraction values and metadata. Review never mutates this object.
class ExtractedReceipt {
  ExtractedReceipt({
    this.merchant,
    this.date,
    this.currency,
    this.total,
    this.receiptNumber,
    Set<ReceiptField> unreadableFields = const {},
  }) : unreadableFields = Set.unmodifiable(unreadableFields);

  final String? merchant;
  final String? date;
  final String? currency;
  final double? total;
  final String? receiptNumber;
  final Set<ReceiptField> unreadableFields;
}

/// Validated in-memory values. The decimal string is exact (two places), so
/// confirmation does not introduce binary floating-point rounding or truncation.
class ConfirmedReceipt {
  const ConfirmedReceipt({
    required this.merchant,
    required this.date,
    required this.currency,
    required this.total,
    required this.receiptNumber,
  });

  final String merchant;
  final DateTime date;
  final String currency;
  final String total;
  final String receiptNumber;
}

/// Owned by Preview and shared with Review and Summary for this scan only.
class ReceiptReviewSession {
  ReceiptReviewSession({
    required this.image,
    required this.extraction,
    required this.isMock,
  });

  final ReceiptImage image;
  final ExtractedReceipt extraction;
  final bool isMock;
  ConfirmedReceipt? confirmed;

  void clear() => confirmed = null;
}
