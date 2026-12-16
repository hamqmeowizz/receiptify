import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../models/receipt_image.dart';
import '../models/receipt_image_failure.dart';

abstract interface class ReceiptImageService {
  Future<ReceiptImage?> pick(ReceiptImageSource source);
  Future<ReceiptImage?> recoverLostImage();
}

class ImagePickerReceiptService implements ReceiptImageService {
  ImagePickerReceiptService({ImagePicker? picker, File? recoveryMarker})
    : _picker = picker ?? ImagePicker(),
      _recoveryMarker =
          recoveryMarker ??
          File('${Directory.systemTemp.path}/receiptify_picker_source.txt');

  final ImagePicker _picker;
  final File _recoveryMarker;
  bool _busy = false;

  bool get _isAndroid => defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<ReceiptImage?> pick(ReceiptImageSource source) async {
    if (_busy) return null;
    _busy = true;
    try {
      // Only a source name is cached, so an Android process restart can retain
      // the correct Retake/Change action. The image itself stays in picker cache.
      if (_isAndroid) {
        await _recoveryMarker.writeAsString(source.name, flush: true);
      }
      final file = await _picker.pickImage(
        source: source == ReceiptImageSource.camera
            ? ImageSource.camera
            : ImageSource.gallery,
        requestFullMetadata: false,
        // No resize or quality reduction: preserve the receipt's small text.
      );
      return file == null ? null : await _validate(file, source);
    } on PlatformException catch (error) {
      throw _platformFailure(error.code, source);
    } on ReceiptImageFailure {
      rethrow;
    } on FileSystemException {
      throw ReceiptImageFailure(
        ReceiptImageFailureKind.loadingFailed,
        source: source,
      );
    } catch (_) {
      throw ReceiptImageFailure(
        ReceiptImageFailureKind.unexpected,
        source: source,
      );
    } finally {
      if (_isAndroid) await _clearMarker();
      _busy = false;
    }
  }

  @override
  Future<ReceiptImage?> recoverLostImage() async {
    if (!_isAndroid || _busy) return null;
    _busy = true;
    var source = ReceiptImageSource.gallery;
    try {
      try {
        if (await _recoveryMarker.exists()) {
          final saved = await _recoveryMarker.readAsString();
          if (saved == ReceiptImageSource.camera.name) {
            source = ReceiptImageSource.camera;
          }
        }
      } on FileSystemException {
        // Android may purge its cache. Gallery is the safe fallback source.
      }
      final response = await _picker.retrieveLostData();
      if (response.isEmpty) return null;
      if (response.exception case final error?) {
        throw _platformFailure(error.code, source);
      }
      if (response.type == RetrieveType.video) {
        throw ReceiptImageFailure(
          ReceiptImageFailureKind.invalidImage,
          source: source,
        );
      }
      final files = response.files;
      final file = files != null && files.isNotEmpty
          ? files.first
          : response.file;
      return file == null ? null : await _validate(file, source);
    } on ReceiptImageFailure {
      rethrow;
    } on PlatformException catch (error) {
      throw _platformFailure(error.code, source);
    } on FileSystemException {
      throw ReceiptImageFailure(
        ReceiptImageFailureKind.loadingFailed,
        source: source,
      );
    } catch (_) {
      throw ReceiptImageFailure(
        ReceiptImageFailureKind.unexpected,
        source: source,
      );
    } finally {
      await _clearMarker();
      _busy = false;
    }
  }

  Future<ReceiptImage> _validate(XFile file, ReceiptImageSource source) async {
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) {
      throw ReceiptImageFailure(
        ReceiptImageFailureKind.invalidImage,
        source: source,
      );
    }
    ui.ImmutableBuffer? buffer;
    ui.ImageDescriptor? descriptor;
    ui.Codec? codec;
    try {
      buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      descriptor = await ui.ImageDescriptor.encoded(buffer);
      // Validate actual decoding at a small size without changing the file.
      codec = await descriptor.instantiateCodec(
        targetWidth: descriptor.width > 64 ? 64 : descriptor.width,
      );
      final frame = await codec.getNextFrame();
      frame.image.dispose();
      return ReceiptImage(
        file: file,
        source: source,
        pixelWidth: descriptor.width,
        pixelHeight: descriptor.height,
      );
    } catch (_) {
      throw ReceiptImageFailure(
        ReceiptImageFailureKind.invalidImage,
        source: source,
      );
    } finally {
      codec?.dispose();
      descriptor?.dispose();
      buffer?.dispose();
    }
  }

  Future<void> _clearMarker() async {
    try {
      if (await _recoveryMarker.exists()) await _recoveryMarker.delete();
    } on FileSystemException {
      // Cache cleanup must not turn a successful pick/cancellation into an error.
    }
  }

  ReceiptImageFailure _platformFailure(String code, ReceiptImageSource source) {
    final kind = switch (code.toLowerCase()) {
      'camera_access_denied' ||
      'camera_access_restricted' => ReceiptImageFailureKind.cameraDenied,
      'photo_access_denied' ||
      'photo_access_restricted' => ReceiptImageFailureKind.photosDenied,
      'camera_unavailable' ||
      'no_available_camera' ||
      'no_camera' ||
      'activity_not_found' => ReceiptImageFailureKind.cameraUnavailable,
      'invalid_image' ||
      'invalid_image_data' => ReceiptImageFailureKind.invalidImage,
      _ => ReceiptImageFailureKind.unexpected,
    };
    return ReceiptImageFailure(kind, source: source);
  }
}
