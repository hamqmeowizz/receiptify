import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

enum ReceiptImageSource { camera, gallery }

/// A validated, session-local image. Processing adapters consume [readBytes].
/// No uploads, Base64 conversion, or permanent gallery copies are made here.
class ReceiptImage {
  const ReceiptImage({
    required this.file,
    required this.source,
    required this.pixelWidth,
    required this.pixelHeight,
  });

  final XFile file;
  final ReceiptImageSource source;
  final int pixelWidth;
  final int pixelHeight;

  String get localPath => file.path;
  Future<Uint8List> readBytes() => file.readAsBytes();
}
