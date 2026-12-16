import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/constants/app_assets.dart';
import '../core/theme/app_colors.dart';

/// Only this illustration and the dots listen to the screen's controller.
/// The bitmap and corner brackets are cached behind repaint boundaries.
class ReceiptScanningIllustration extends StatelessWidget {
  const ReceiptScanningIllustration({
    super.key,
    required this.animation,
    required this.motionEnabled,
  });

  final Animation<double> animation;
  final bool motionEnabled;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: AspectRatio(
          aspectRatio: 1.05,
          child: ClipRect(
            child: Stack(
              fit: StackFit.expand,
              children: [
                const RepaintBoundary(
                  child: CustomPaint(painter: _BlackCornersPainter()),
                ),
                AnimatedBuilder(
                  animation: animation,
                  child: RepaintBoundary(
                    child: Transform.scale(
                      // The supplied artwork has transparent margins. This
                      // keeps its proportions and fills the frame with its art.
                      scale: 1.25,
                      child: Image.asset(
                        AppAssets.scanningMascot,
                        key: const ValueKey('scanning-mascot'),
                        fit: BoxFit.contain,
                        excludeFromSemantics: true,
                      ),
                    ),
                  ),
                  builder: (context, child) => Transform.translate(
                    key: const ValueKey('scanning-mascot-float'),
                    offset: Offset(
                      0,
                      motionEnabled
                          ? math.sin(animation.value * 2 * math.pi) * 3
                          : 0,
                    ),
                    child: child,
                  ),
                ),
                // Painted last, in front of the mascot, and clipped inside the
                // frame even at the extremes of its glow.
                IgnorePointer(
                  child: CustomPaint(
                    key: const ValueKey('scanning-line'),
                    painter: ScanningLinePainter(
                      animation: animation,
                      motionEnabled: motionEnabled,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ScanningLinePainter extends CustomPainter {
  ScanningLinePainter({required this.animation, required this.motionEnabled})
    : super(repaint: animation);

  final Animation<double> animation;
  final bool motionEnabled;

  double get position =>
      motionEnabled ? (1 - math.cos(animation.value * 2 * math.pi)) / 2 : 0.5;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = (Offset.zero & size).deflate(16);
    canvas.clipRect(bounds);
    final y = bounds.top + 8 + (bounds.height - 16) * position;
    final line = RRect.fromRectAndRadius(
      Rect.fromLTWH(bounds.left + 5, y - 2.5, bounds.width - 10, 5),
      const Radius.circular(3),
    );
    canvas.drawRRect(
      line,
      Paint()
        ..color = AppColors.lime.withValues(alpha: 0.6)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawRRect(line, Paint()..color = AppColors.lime);
  }

  @override
  bool shouldRepaint(ScanningLinePainter oldDelegate) =>
      oldDelegate.animation != animation ||
      oldDelegate.motionEnabled != motionEnabled;
}

class _BlackCornersPainter extends CustomPainter {
  const _BlackCornersPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = (Offset.zero & size).deflate(10);
    final paint = Paint()
      ..color = AppColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    for (final (point, x, y) in [
      (bounds.topLeft, 1, 1),
      (bounds.topRight, -1, 1),
      (bounds.bottomLeft, 1, -1),
      (bounds.bottomRight, -1, -1),
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(point.dx + 32 * x, point.dy)
          ..lineTo(point.dx + 10 * x, point.dy)
          ..quadraticBezierTo(point.dx, point.dy, point.dx, point.dy + 10 * y)
          ..lineTo(point.dx, point.dy + 32 * y),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_BlackCornersPainter oldDelegate) => false;
}

class ProcessingDots extends StatelessWidget {
  const ProcessingDots({
    super.key,
    required this.animation,
    required this.motionEnabled,
  });

  final Animation<double> animation;
  final bool motionEnabled;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, _) => Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(3, (index) {
            final pulse = motionEnabled
                ? math
                      .pow(
                        (1 +
                                math.cos(
                                  (animation.value - index / 3) * 2 * math.pi,
                                )) /
                            2,
                        6,
                      )
                      .toDouble()
                : (index == 1 ? 1.0 : 0.0);
            return SizedBox.square(
              dimension: 30,
              child: Center(
                child: Container(
                  key: ValueKey('processing-dot-$index'),
                  width: 12 + 4 * pulse,
                  height: 12 + 4 * pulse,
                  decoration: BoxDecoration(
                    color: Color.lerp(AppColors.ink, AppColors.lime, pulse),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    ),
  );
}
