import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:receiptify/models/receipt_image.dart';
import 'package:receiptify/models/receipt_image_failure.dart';
import 'package:receiptify/services/receipt_image_service.dart';

class StubNativePicker extends ImagePicker {
  Future<XFile?> Function(ImageSource source)? handler;
  LostDataResponse lost = LostDataResponse.empty();
  int pickCalls = 0;
  int recoveryCalls = 0;
  bool? fullMetadata;
  int? quality;
  double? width;
  double? height;

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    pickCalls++;
    fullMetadata = requestFullMetadata;
    quality = imageQuality;
    width = maxWidth;
    height = maxHeight;
    return handler == null ? null : await handler!(source);
  }

  @override
  Future<LostDataResponse> retrieveLostData() async {
    recoveryCalls++;
    return lost;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late StubNativePicker picker;
  late Directory temporary;
  late File marker;
  late ImagePickerReceiptService service;
  final fixture = File('test/fixtures/receipt_assignment.png').absolute;

  setUp(() async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final root = Directory('build/test-data/image-service').absolute;
    await root.create(recursive: true);
    temporary = await root.createTemp('receiptify-');
    marker = File('${temporary.path}/source.txt');
    picker = StubNativePicker();
    service = ImagePickerReceiptService(picker: picker, recoveryMarker: marker);
  });

  tearDown(() async {
    debugDefaultTargetPlatformOverride = null;
    final root = await Directory('build/test-data/image-service')
        .resolveSymbolicLinks();
    final resolved = await temporary.resolveSymbolicLinks();
    if (!resolved.startsWith('$root${Platform.pathSeparator}')) {
      throw StateError('Test cleanup escaped its dedicated directory');
    }
    await temporary.delete(recursive: true);
  });

  for (final source in ReceiptImageSource.values) {
    test(
      '$source preserves original quality and provides bytes for Phase 5',
      () async {
        ImageSource? nativeSource;
        picker.handler = (source) async {
          nativeSource = source;
          return XFile(fixture.path);
        };
        final image = await service.pick(source);
        expect(image, isNotNull);
        expect(image!.source, source);
        expect(image.pixelWidth, 900);
        expect(image.pixelHeight, 1350);
        expect(
          nativeSource,
          source == ReceiptImageSource.camera
              ? ImageSource.camera
              : ImageSource.gallery,
        );
        expect(picker.quality, isNull);
        expect(picker.width, isNull);
        expect(picker.height, isNull);
        expect(picker.fullMetadata, isFalse);
        expect(await image.readBytes(), await fixture.readAsBytes());
        expect(await fixture.exists(), isTrue);
        expect(await marker.exists(), isFalse);
      },
    );
  }

  test(
    'Native cancellation returns null without an error or retained marker',
    () async {
      expect(await service.pick(ReceiptImageSource.gallery), isNull);
      expect(await marker.exists(), isFalse);
    },
  );

  test('Only one native picker can run at a time', () async {
    final result = Completer<XFile?>();
    final entered = Completer<void>();
    picker.handler = (_) {
      entered.complete();
      return result.future;
    };
    final first = service.pick(ReceiptImageSource.camera);
    await entered.future;
    expect(await marker.readAsString(), 'camera');
    expect(await service.pick(ReceiptImageSource.gallery), isNull);
    expect(picker.pickCalls, 1);
    result.complete(null);
    await first;
    expect(await marker.exists(), isFalse);
  });

  for (final entry in {
    'camera_access_denied': ReceiptImageFailureKind.cameraDenied,
    'camera_access_restricted': ReceiptImageFailureKind.cameraDenied,
    'photo_access_denied': ReceiptImageFailureKind.photosDenied,
    'photo_access_restricted': ReceiptImageFailureKind.photosDenied,
    'no_available_camera': ReceiptImageFailureKind.cameraUnavailable,
    'camera_unavailable': ReceiptImageFailureKind.cameraUnavailable,
    'invalid_image': ReceiptImageFailureKind.invalidImage,
    'unknown_failure': ReceiptImageFailureKind.unexpected,
  }.entries) {
    test('${entry.key} is mapped to a safe, typed failure', () async {
      picker.handler = (_) async => throw PlatformException(code: entry.key);
      await expectLater(
        service.pick(ReceiptImageSource.camera),
        throwsA(
          isA<ReceiptImageFailure>().having(
            (error) => error.kind,
            'kind',
            entry.value,
          ),
        ),
      );
      expect(await marker.exists(), isFalse);
    });
  }

  for (final data in [
    <int>[],
    [1, 2, 3, 4],
  ]) {
    test('Empty or corrupt data is rejected before Preview: $data', () async {
      final corrupt = await File('${temporary.path}/invalid.png')
          .writeAsBytes(data);
      picker.handler = (_) async => XFile(corrupt.path);
      await expectLater(
        service.pick(ReceiptImageSource.gallery),
        throwsA(
          isA<ReceiptImageFailure>().having(
            (error) => error.kind,
            'kind',
            ReceiptImageFailureKind.invalidImage,
          ),
        ),
      );
      expect(await corrupt.exists(), isTrue);
    });
  }

  test('An unavailable image file becomes a loading failure', () async {
    picker.handler = (_) async => XFile('${temporary.path}/missing.png');
    await expectLater(
      service.pick(ReceiptImageSource.gallery),
      throwsA(
        isA<ReceiptImageFailure>().having(
          (error) => error.kind,
          'kind',
          ReceiptImageFailureKind.loadingFailed,
        ),
      ),
    );
  });

  test('Lost camera result restores its source and only one image', () async {
    await marker.writeAsString('camera');
    picker.lost = LostDataResponse(
      type: RetrieveType.image,
      files: [XFile(fixture.path), XFile(fixture.path)],
    );
    final recovered = await service.recoverLostImage();
    expect(recovered!.source, ReceiptImageSource.camera);
    expect(await recovered.readBytes(), await fixture.readAsBytes());
    expect(picker.recoveryCalls, 1);
    expect(picker.pickCalls, 0);
    expect(await marker.exists(), isFalse);
  });

  test(
    'Purged source metadata uses gallery as a safe recovery fallback',
    () async {
      picker.lost = LostDataResponse(
        type: RetrieveType.image,
        files: [XFile(fixture.path)],
      );
      expect(
        (await service.recoverLostImage())!.source,
        ReceiptImageSource.gallery,
      );
    },
  );

  test('An empty recovery result is a silent no-op', () async {
    expect(await service.recoverLostImage(), isNull);
  });

  test(
    'Lost-data exceptions use the same branded failure categories',
    () async {
      picker.lost = LostDataResponse(
        exception: PlatformException(code: 'photo_access_denied'),
      );
      await expectLater(
        service.recoverLostImage(),
        throwsA(
          isA<ReceiptImageFailure>().having(
            (error) => error.kind,
            'kind',
            ReceiptImageFailureKind.photosDenied,
          ),
        ),
      );
    },
  );

  test('Lost-data retrieval is Android-only', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(await service.recoverLostImage(), isNull);
    expect(picker.recoveryCalls, 0);
  });
}
