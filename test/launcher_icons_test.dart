import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('All Android launcher densities decode at their required sizes', (
    tester,
  ) async {
    await tester.runAsync(() async {
      for (final entry in {
        'mdpi': 1.0,
        'hdpi': 1.5,
        'xhdpi': 2.0,
        'xxhdpi': 3.0,
        'xxxhdpi': 4.0,
      }.entries) {
        for (final variant in [
          'ic_launcher',
          'ic_launcher_round',
          'ic_launcher_foreground',
        ]) {
          final size =
              ((variant.endsWith('foreground') ? 108 : 48) * entry.value)
                  .round();
          final codec = await ui.instantiateImageCodec(
            await File(
              'android/app/src/main/res/mipmap-${entry.key}/$variant.png',
            ).readAsBytes(),
          );
          final image = (await codec.getNextFrame()).image;
          expect(image.width, size);
          expect(image.height, size);
          image.dispose();
          codec.dispose();
        }
      }
    });
  });

  testWidgets(
    'Adaptive artwork survives circle, rounded-square and squircle masks',
    (tester) async {
      await tester.runAsync(() async {
        final codec = await ui.instantiateImageCodec(
          await File(
            'android/app/src/main/res/mipmap-xxxhdpi/ic_launcher_foreground.png',
          ).readAsBytes(),
        );
        final image = (await codec.getNextFrame()).image;
        final pixels = (await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        var inkCount = 0;
        var maxRadius = 0.0;
        for (var y = 0; y < image.height; y++) {
          for (var x = 0; x < image.width; x++) {
            final index = (y * image.width + x) * 4;
            if (pixels.getUint8(index) < 64 &&
                pixels.getUint8(index + 1) < 64 &&
                pixels.getUint8(index + 2) < 64) {
              inkCount++;
              final radius =
                  math.sqrt(
                    math.pow(x + 0.5 - image.width / 2, 2) +
                        math.pow(y + 0.5 - image.height / 2, 2),
                  ) /
                  4;
              maxRadius = math.max(maxRadius, radius);
            }
          }
        }
        expect(inkCount, greaterThan(5000));
        // The 66dp safe circle is inside all three supported launcher masks.
        expect(maxRadius, lessThan(33));
        expect(
          [pixels.getUint8(0), pixels.getUint8(1), pixels.getUint8(2)],
          [193, 250, 82],
        );
        image.dispose();
        codec.dispose();
      });
    },
  );

  testWidgets('Every iOS catalogue icon is correctly sized RGB without alpha', (
    tester,
  ) async {
    await tester.runAsync(() async {
      const root = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
      final catalogue =
          jsonDecode(await File('$root/Contents.json').readAsString()) as Map;
      for (final entry in catalogue['images'] as List) {
        final bytes = await File('$root/${entry['filename']}').readAsBytes();
        expect(bytes[25], 2, reason: 'PNG RGB colour type, no alpha channel');
        final size =
            (double.parse((entry['size'] as String).split('x').first) *
                    double.parse(
                      (entry['scale'] as String).replaceAll('x', ''),
                    ))
                .round();
        final codec = await ui.instantiateImageCodec(bytes);
        final image = (await codec.getNextFrame()).image;
        expect(image.width, size);
        expect(image.height, size);
        image.dispose();
        codec.dispose();
      }
    });
  });

  test('Native icon wiring preserves the dedicated branded splash', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(manifest, contains('android:roundIcon="@mipmap/ic_launcher_round"'));
    for (final name in ['ic_launcher', 'ic_launcher_round']) {
      final xml = File('android/app/src/main/res/mipmap-anydpi-v26/$name.xml')
          .readAsStringSync();
      expect(xml, contains('@color/receiptify_lime'));
      expect(xml, contains('@mipmap/ic_launcher_foreground'));
    }
    final styles = File('android/app/src/main/res/values-v31/styles.xml')
        .readAsStringSync();
    expect(styles, contains('@drawable/splash_empty'));
  });
}
