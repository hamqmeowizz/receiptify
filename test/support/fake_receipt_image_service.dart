import 'package:receiptify/models/receipt_image.dart';
import 'package:receiptify/services/receipt_image_service.dart';

class FakeReceiptImageService implements ReceiptImageService {
  Future<ReceiptImage?> Function(ReceiptImageSource source)? onPick;
  Future<ReceiptImage?> Function()? onRecover;
  final List<ReceiptImageSource> requestedSources = [];
  int recoveryCalls = 0;

  @override
  Future<ReceiptImage?> pick(ReceiptImageSource source) async {
    requestedSources.add(source);
    return onPick == null ? null : await onPick!(source);
  }

  @override
  Future<ReceiptImage?> recoverLostImage() async {
    recoveryCalls++;
    return onRecover == null ? null : await onRecover!();
  }
}
