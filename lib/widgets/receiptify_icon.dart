import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

enum ReceiptifyIconData {
  camera,
  gallery,
  settings,
  lightbulb,
  back,
  close,
  refresh,
  scan,
  warning,
  cancel,
  calendar,
  expand,
  checkCircle,
  eye,
  eyeOff,
  link,
  connectionOff,
  question,
  lock,
}

/// Round-stroked outline icons. Containing controls supply accessible labels.
class ReceiptifyIcon extends StatelessWidget {
  const ReceiptifyIcon(this.icon, {super.key, this.size = 32});

  final ReceiptifyIconData icon;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _OutlineIconPainter(icon)),
    ),
  );
}

class _OutlineIconPainter extends CustomPainter {
  const _OutlineIconPainter(this.icon);

  final ReceiptifyIconData icon;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 32, size.height / 32);
    final stroke = Paint()
      ..color = AppColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (icon) {
      case ReceiptifyIconData.eye:
      case ReceiptifyIconData.eyeOff:
        canvas.drawPath(
          Path()
            ..moveTo(2, 16)
            ..quadraticBezierTo(16, -1, 30, 16)
            ..quadraticBezierTo(16, 33, 2, 16),
          stroke,
        );
        canvas.drawCircle(const Offset(16, 16), 4, stroke);
        if (icon == ReceiptifyIconData.eyeOff) {
          canvas.drawLine(const Offset(4, 4), const Offset(28, 28), stroke);
        }
      case ReceiptifyIconData.link:
        canvas.save();
        canvas.translate(16, 16);
        canvas.rotate(-math.pi / 4);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(-6, -15, 12, 18),
            const Radius.circular(6),
          ),
          stroke,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(-6, -3, 12, 18),
            const Radius.circular(6),
          ),
          stroke,
        );
        canvas.restore();
      case ReceiptifyIconData.connectionOff:
        for (final (y, halfWidth) in [(9.0, 12.0), (16.0, 8.0)]) {
          canvas.drawPath(
            Path()
              ..moveTo(16 - halfWidth, y + 2)
              ..quadraticBezierTo(16, y - 8, 16 + halfWidth, y + 2),
            stroke,
          );
        }
        canvas.drawLine(const Offset(4, 4), const Offset(28, 28), stroke);
        canvas.drawCircle(
          const Offset(16, 26),
          1.5,
          Paint()..color = AppColors.ink,
        );
      case ReceiptifyIconData.question:
        canvas.drawPath(
          Path()
            ..moveTo(10, 9)
            ..cubicTo(10, 0, 25, 0, 24, 10)
            ..cubicTo(24, 16, 16, 15, 16, 21),
          stroke,
        );
        canvas.drawCircle(
          const Offset(16, 28),
          1.5,
          Paint()..color = AppColors.ink,
        );
      case ReceiptifyIconData.lock:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(6, 13, 20, 16),
            const Radius.circular(3),
          ),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(10, 13)
            ..lineTo(10, 8)
            ..cubicTo(10, 0, 22, 0, 22, 8)
            ..lineTo(22, 13),
          stroke,
        );
        canvas.drawLine(const Offset(16, 20), const Offset(16, 24), stroke);
      case ReceiptifyIconData.checkCircle:
        canvas.drawCircle(const Offset(16, 16), 13, stroke);
        canvas.drawPath(
          Path()
            ..moveTo(9, 16)
            ..lineTo(14, 21)
            ..lineTo(23, 11),
          stroke,
        );
      case ReceiptifyIconData.calendar:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(4, 7, 24, 22),
            const Radius.circular(3),
          ),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(4, 14)
            ..lineTo(28, 14)
            ..moveTo(10, 3)
            ..lineTo(10, 10)
            ..moveTo(22, 3)
            ..lineTo(22, 10),
          stroke,
        );
      case ReceiptifyIconData.expand:
        canvas.drawPath(
          Path()
            ..moveTo(15, 5)
            ..lineTo(6, 5)
            ..quadraticBezierTo(3, 5, 3, 8)
            ..lineTo(3, 26)
            ..quadraticBezierTo(3, 29, 6, 29)
            ..lineTo(24, 29)
            ..quadraticBezierTo(27, 29, 27, 26)
            ..lineTo(27, 18)
            ..moveTo(19, 3)
            ..lineTo(29, 3)
            ..lineTo(29, 13)
            ..moveTo(29, 3)
            ..lineTo(14, 18),
          stroke,
        );
      case ReceiptifyIconData.cancel:
        canvas.drawCircle(const Offset(16, 16), 13, stroke);
        canvas.drawPath(
          Path()
            ..moveTo(11, 11)
            ..lineTo(21, 21)
            ..moveTo(21, 11)
            ..lineTo(11, 21),
          stroke,
        );
      case ReceiptifyIconData.back:
        canvas.drawPath(
          Path()
            ..moveTo(15, 6)
            ..lineTo(5, 16)
            ..lineTo(15, 26)
            ..moveTo(5, 16)
            ..lineTo(28, 16),
          stroke,
        );
      case ReceiptifyIconData.close:
        canvas.drawPath(
          Path()
            ..moveTo(7, 7)
            ..lineTo(25, 25)
            ..moveTo(25, 7)
            ..lineTo(7, 25),
          stroke,
        );
      case ReceiptifyIconData.scan:
        for (final (x, y, dx, dy) in const [
          (4.0, 4.0, 1, 1),
          (28.0, 4.0, -1, 1),
          (4.0, 28.0, 1, -1),
          (28.0, 28.0, -1, -1),
        ]) {
          canvas.drawPath(
            Path()
              ..moveTo(x + 7 * dx, y)
              ..lineTo(x, y)
              ..lineTo(x, y + 7 * dy),
            stroke,
          );
        }
      case ReceiptifyIconData.refresh:
        canvas.drawArc(
          const Rect.fromLTWH(4, 4, 24, 24),
          -math.pi / 4,
          math.pi * 1.65,
          false,
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(27, 3)
            ..lineTo(27, 11)
            ..lineTo(19, 11),
          stroke,
        );
      case ReceiptifyIconData.warning:
        canvas.drawPath(
          Path()
            ..moveTo(14, 4)
            ..quadraticBezierTo(16, 1, 18, 4)
            ..lineTo(30, 26)
            ..quadraticBezierTo(31, 29, 28, 29)
            ..lineTo(4, 29)
            ..quadraticBezierTo(1, 29, 2, 26)
            ..close(),
          stroke,
        );
        canvas.drawLine(const Offset(16, 10), const Offset(16, 19), stroke);
        canvas.drawCircle(const Offset(16, 24), 0.6, stroke);
      case ReceiptifyIconData.camera:
        final body = Path()
          ..moveTo(11, 7)
          ..lineTo(13, 3.5)
          ..lineTo(20, 3.5)
          ..lineTo(22, 7)
          ..lineTo(26, 7)
          ..quadraticBezierTo(29, 7, 29, 10)
          ..lineTo(29, 25)
          ..quadraticBezierTo(29, 28, 26, 28)
          ..lineTo(6, 28)
          ..quadraticBezierTo(3, 28, 3, 25)
          ..lineTo(3, 10)
          ..quadraticBezierTo(3, 7, 6, 7)
          ..close();
        canvas.drawPath(body, stroke);
        canvas.drawCircle(const Offset(16, 17), 6, stroke);
      case ReceiptifyIconData.gallery:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(3, 3, 26, 26),
            const Radius.circular(3),
          ),
          stroke,
        );
        canvas.drawCircle(const Offset(22, 10), 2, stroke);
        canvas.drawPath(
          Path()
            ..moveTo(3, 24)
            ..lineTo(12, 15)
            ..lineTo(21, 24)
            ..lineTo(24, 21)
            ..lineTo(29, 26),
          stroke,
        );
      case ReceiptifyIconData.settings:
        final gear = Path();
        for (var i = 0; i < 64; i++) {
          final angle = i * math.pi / 32 - math.pi / 2;
          final radius = switch (i % 8) {
            0 || 1 || 6 || 7 => 10.0,
            _ => 13.0,
          };
          final point = Offset(
            16 + math.cos(angle) * radius,
            16 + math.sin(angle) * radius,
          );
          if (i == 0) {
            gear.moveTo(point.dx, point.dy);
          } else {
            gear.lineTo(point.dx, point.dy);
          }
        }
        canvas.drawPath(gear..close(), stroke);
        canvas.drawCircle(const Offset(16, 16), 4.5, stroke);
      case ReceiptifyIconData.lightbulb:
        canvas.drawPath(
          Path()
            ..moveTo(12, 24)
            ..lineTo(12, 21)
            ..cubicTo(12, 18, 8, 17, 8, 12)
            ..cubicTo(8, 1, 24, 1, 24, 12)
            ..cubicTo(24, 17, 20, 18, 20, 21)
            ..lineTo(20, 24)
            ..close(),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(13, 28)
            ..quadraticBezierTo(16, 31, 19, 28),
          stroke,
        );
        for (final line in const [
          [16.0, 0.0, 16.0, 1.0],
          [5.0, 2.0, 7.0, 4.0],
          [27.0, 2.0, 25.0, 4.0],
          [1.0, 11.0, 4.0, 11.0],
          [28.0, 11.0, 31.0, 11.0],
        ]) {
          canvas.drawLine(
            Offset(line[0], line[1]),
            Offset(line[2], line[3]),
            stroke,
          );
        }
    }
  }

  @override
  bool shouldRepaint(_OutlineIconPainter oldDelegate) =>
      oldDelegate.icon != icon;
}
