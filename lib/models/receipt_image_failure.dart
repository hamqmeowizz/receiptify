import 'receipt_image.dart';

enum ReceiptImageFailureKind {
  cameraDenied,
  photosDenied,
  cameraUnavailable,
  invalidImage,
  loadingFailed,
  unexpected,
}

/// Contains no image contents, file paths, or raw platform error messages.
class ReceiptImageFailure implements Exception {
  const ReceiptImageFailure(this.kind, {required this.source});

  final ReceiptImageFailureKind kind;
  final ReceiptImageSource source;
}
