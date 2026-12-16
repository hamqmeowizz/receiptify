import '../models/receipt_data.dart';

/// Assignment examples, deliberately separate from widgets and API parsing.
abstract final class MockReceiptFixtures {
  static final supermarket = ExtractedReceipt(
    merchant: 'Pasar Ceria Taman Anggerik (Fictional)',
    date: '2026-11-21',
    currency: 'MYR',
    total: 86.35,
    receiptNumber: 'PC-000812/26',
  );
  static final restaurant = ExtractedReceipt(
    merchant: 'Dapur Senja Bandar Melati (Fictional)',
    date: '2026-11-22',
    currency: 'MYR',
    total: 32.80,
    receiptNumber: 'DS-0042/26',
  );
  static final missingMerchant = ExtractedReceipt(
    date: '2026-11-23',
    currency: 'MYR',
    total: 18.90,
    receiptNumber: 'MY-0007',
    unreadableFields: {ReceiptField.merchant},
  );
  static final missingDate = ExtractedReceipt(
    merchant: 'Kedai Buku Bintang Reka (Fictional)',
    currency: 'MYR',
    total: 24.50,
    receiptNumber: 'KB-0012/26',
    unreadableFields: {ReceiptField.date},
  );
  static final longMalaysianReceipt = ExtractedReceipt(
    merchant: 'Pasar Raya Seri Pelangi dan Pusat Keperluan Keluarga Cawangan Taman Harmoni Kuala Lumpur (Fictional)',
    date: '2026-11-24',
    currency: 'MYR',
    total: 1284.60,
    receiptNumber: '000001/MYR-KL-PELANGI-2026-11-24-CUSTOMER-COPY-0123456789',
  );
  static final missingReceiptNumber = ExtractedReceipt(
    merchant: 'Campus Print Shop',
    date: '2026-11-20',
    currency: 'MYR',
    total: 7.40,
    unreadableFields: {ReceiptField.receiptNumber},
  );
  static final missingTotal = ExtractedReceipt(
    merchant: 'Campus Print Shop',
    date: '2026-11-20',
    currency: 'MYR',
    receiptNumber: 'CPS-1024',
    unreadableFields: {ReceiptField.total},
  );
  static final complete = ExtractedReceipt(
    merchant: 'Campus Print Shop',
    date: '2026-11-20',
    currency: 'MYR',
    total: 7.40,
    receiptNumber: 'CPS-1024',
  );
  static final multipleMissing = ExtractedReceipt(
    merchant: 'Campus Print Shop',
    currency: 'MYR',
    total: 7.40,
    unreadableFields: {ReceiptField.date, ReceiptField.receiptNumber},
  );
  static final allUnreadable = ExtractedReceipt(
    unreadableFields: ReceiptField.values.toSet(),
  );
}
