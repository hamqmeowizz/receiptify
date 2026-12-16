// Deterministic platform asset sizing, using only the existing Flutter SDK.
// Run explicitly: flutter test tool/generate_launcher_icons.dart
// The supplied artwork is never modified. No generative artwork is used.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

const _lime = ui.Color(0xFFC1FA52);

void main() {
  testWidgets('Generate Android and iOS Receiptify launcher resources', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(
        await File('assets/images/receiptify_icon.png').readAsBytes(),
      );
      final source = (await codec.getNextFrame()).image;
      expect(source.width, source.height);
      const densities = {
        'mdpi': 1.0,
        'hdpi': 1.5,
        'xhdpi': 2.0,
        'xxhdpi': 3.0,
        'xxxhdpi': 4.0,
      };
      for (final entry in densities.entries) {
        final directory = 'android/app/src/main/res/mipmap-${entry.key}';
        await _write(
          source,
          '$directory/ic_launcher.png',
          (48 * entry.value).round(),
        );
        await _write(
          source,
          '$directory/ic_launcher_round.png',
          (48 * entry.value).round(),
          round: true,
        );
        // A 108dp layer with the original square at 64% puts every black
        // artwork pixel inside the centred 66dp circular safe zone. Exact lime
        // fills the outer canvas; the supplied artwork keeps its own texture.
        await _write(
          source,
          '$directory/ic_launcher_foreground.png',
          (108 * entry.value).round(),
          scale: 0.64,
        );
      }
      final catalogue = File(
        'ios/Runner/Assets.xcassets/AppIcon.appiconset/Contents.json',
      );
      final images =
          (jsonDecode(await catalogue.readAsString()) as Map)['images'] as List;
      for (final image in images) {
        final points = double.parse((image['size'] as String).split('x').first);
        final scale = double.parse(
          (image['scale'] as String).replaceAll('x', ''),
        );
        await _write(
          source,
          '${catalogue.parent.path}/${image['filename']}',
          (points * scale).round(),
        );
      }
      source.dispose();
      codec.dispose();
    });
  });
}

Future<void> _write(
  ui.Image source,
  String path,
  int size, {
  double scale = 1,
  bool round = false,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  if (round) {
    canvas.clipPath(
      ui.Path()
        ..addOval(ui.Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble())),
    );
  }
  canvas.drawColor(_lime, ui.BlendMode.src);
  final extent = size * scale;
  canvas.drawImageRect(
    source,
    ui.Rect.fromLTWH(0, 0, source.width.toDouble(), source.height.toDouble()),
    ui.Rect.fromLTWH((size - extent) / 2, (size - extent) / 2, extent, extent),
    ui.Paint()..filterQuality = ui.FilterQuality.high,
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(size, size);
  final file = File(path);
  await file.parent.create(recursive: true);
  if (round) {
    await file.writeAsBytes(
      (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer
          .asUint8List(),
    );
  } else {
    // iOS requires an opaque icon. Encode RGB explicitly (PNG colour type 2),
    // rather than leaving an unused alpha channel in an otherwise opaque PNG.
    final rgba = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    final scanlines = BytesBuilder();
    for (var y = 0; y < size; y++) {
      scanlines.addByte(0);
      for (var x = 0; x < size; x++) {
        final index = (y * size + x) * 4;
        scanlines.add([
          rgba.getUint8(index),
          rgba.getUint8(index + 1),
          rgba.getUint8(index + 2),
        ]);
      }
    }
    final header = ByteData(13)
      ..setUint32(0, size)
      ..setUint32(4, size)
      ..setUint8(8, 8)
      ..setUint8(9, 2);
    await file.writeAsBytes([
      137,
      80,
      78,
      71,
      13,
      10,
      26,
      10,
      ..._chunk('IHDR', header.buffer.asUint8List()),
      ..._chunk('IDAT', ZLibEncoder().convert(scanlines.takeBytes())),
      ..._chunk('IEND', const []),
    ]);
  }
  image.dispose();
  picture.dispose();
}

List<int> _chunk(String name, List<int> data) {
  final body = [...ascii.encode(name), ...data];
  var crc = 0xffffffff;
  for (final byte in body) {
    crc ^= byte;
    for (var bit = 0; bit < 8; bit++) {
      crc = (crc & 1) != 0 ? (crc >> 1) ^ 0xedb88320 : crc >> 1;
    }
  }
  final length = ByteData(4)..setUint32(0, data.length);
  final checksum = ByteData(4)..setUint32(0, crc ^ 0xffffffff);
  return [
    ...length.buffer.asUint8List(),
    ...body,
    ...checksum.buffer.asUint8List(),
  ];
}
