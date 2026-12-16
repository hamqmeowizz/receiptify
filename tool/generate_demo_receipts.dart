// Generate deterministic fictional test documents using Flutter's drawing API.
// Run explicitly: flutter test tool/generate_demo_receipts.dart
// Production UI never imports or bundles these documents.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Generate assignment receipt and total-cropped fixture', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await (FontLoader(
        'DMSans',
      )..addFont(rootBundle.load('assets/fonts/DMSans-Variable.ttf'))).load();
      for (final cropped in [false, true]) {
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        final height = cropped ? 760 : 1350;
        canvas.drawColor(const Color(0xFF77766F), BlendMode.src);
        final paper = Path()
          ..moveTo(112, 60)
          ..lineTo(788, 60)
          ..lineTo(788, 1260);
        for (var x = 788.0; x >= 112; x -= 26) {
          paper.lineTo(x, ((788 - x) ~/ 26).isEven ? 1260 : 1246);
        }
        paper
          ..lineTo(112, 60)
          ..close();
        canvas.drawPath(
          paper.shift(const Offset(8, 10)),
          Paint()..color = const Color(0xFF44443F),
        );
        canvas.drawPath(paper, Paint()..color = const Color(0xFFFEFCF6));
        final random = math.Random(632);
        for (var i = 0; i < 2500; i++) {
          canvas.drawCircle(
            Offset(
              114 + random.nextDouble() * 670,
              62 + random.nextDouble() * 1175,
            ),
            0.5 + random.nextDouble(),
            Paint()..color = const Color(0x06908A78),
          );
        }
        void text(
          String value,
          double y, {
          double size = 26,
          bool bold = false,
          TextAlign align = TextAlign.left,
        }) {
          final painter = TextPainter(
            text: TextSpan(
              text: value,
              style: TextStyle(
                fontFamily: 'DMSans',
                fontSize: size,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
                color: const Color(0xFF111111),
              ),
            ),
            textDirection: TextDirection.ltr,
            textAlign: align,
          )..layout(minWidth: 568, maxWidth: 568);
          painter.paint(canvas, Offset(166, y));
          painter.dispose();
        }

        void rule(double y) {
          for (double x = 166; x < 734; x += 18) {
            canvas.drawLine(
              Offset(x, y),
              Offset(math.min(x + 11, 734), y),
              Paint()
                ..color = const Color(0xFF333333)
                ..strokeWidth = 2,
            );
          }
        }

        text(
          'CAMPUS\nPRINT SHOP',
          112,
          size: 46,
          bold: true,
          align: TextAlign.center,
        );
        text(
          'FICTIONAL RECEIPT - DEMO ONLY',
          256,
          size: 18,
          align: TextAlign.center,
        );
        text('20 NOV 2026', 330, size: 32, bold: true, align: TextAlign.center);
        rule(405);
        text('Receipt no.', 444, size: 25);
        // Deliberately unreadable ink: no concealed genuine receipt identifier.
        for (var i = 0; i < 18; i++) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(
                444 + random.nextDouble() * 80,
                446 + random.nextDouble() * 13,
                90 + random.nextDouble() * 50,
                7 + random.nextDouble() * 13,
              ),
              const Radius.circular(4),
            ),
            Paint()
              ..color = Color.fromARGB(80 + random.nextInt(70), 90, 90, 85),
          );
        }
        text('Printing', 582, size: 29);
        text('RM5.40', 582, size: 29, align: TextAlign.right);
        text('Binding', 644, size: 29);
        text('RM2.00', 644, size: 29, align: TextAlign.right);
        rule(732);
        text('TOTAL', 790, size: 36, bold: true);
        text('RM7.40', 790, size: 36, bold: true, align: TextAlign.right);
        // A harmless barcode-like decoration, no payment or personal data.
        var barcodeX = 204.0;
        for (var i = 0; i < 74; i++) {
          final width = i % 3 == 0 ? 4.0 : 2.0;
          canvas.drawRect(
            Rect.fromLTWH(barcodeX, 992, width, 88),
            Paint()..color = const Color(0xFF111111),
          );
          barcodeX += width + 3;
        }
        text(
          'No real purchase or personal data',
          1150,
          size: 18,
          align: TextAlign.center,
        );
        final picture = recorder.endRecording();
        final image = await picture.toImage(900, height);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final name = cropped
            ? 'receipt_assignment_total_cropped.png'
            : 'receipt_assignment.png';
        await File('test/fixtures/$name')
            .writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
        picture.dispose();
      }
    });
  });
}
