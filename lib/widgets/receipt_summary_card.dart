import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/constants/design_tokens.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../core/validation/receipt_validation.dart';
import '../models/receipt_data.dart';

/// A real Flutter receipt surface; content determines its height, including
/// wrapped merchant names, large totals and long unbroken receipt identifiers.
class ReceiptSummaryCard extends StatelessWidget {
  const ReceiptSummaryCard({super.key, required this.receipt});

  final ConfirmedReceipt receipt;

  @override
  Widget build(BuildContext context) {
    final total =
        '${receipt.currency} ${ReceiptValidation.formatTotal(receipt.total)!}';
    return CustomPaint(
      painter: const ReceiptPaperPainter(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 22, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              label: 'Total: $total',
              excludeSemantics: true,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.lime,
                  borderRadius: BorderRadius.circular(NeoTokens.radius),
                ),
                child: Text(
                  total,
                  key: const ValueKey('summary-total'),
                  textAlign: TextAlign.center,
                  softWrap: true,
                  style: AppTypography.wordmark.copyWith(
                    fontSize: 40,
                    height: 1.15,
                    letterSpacing: -1.3,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              receipt.merchant,
              key: const ValueKey('summary-merchant'),
              textAlign: TextAlign.center,
              softWrap: true,
              style: AppTypography.heading.copyWith(
                fontSize: 22,
                height: 1.2,
                letterSpacing: -0.5,
              ),
            ),
            const _DashedSeparator(),
            _ReceiptRow(
              label: 'Date',
              value: ReceiptValidation.formatDate(receipt.date),
            ),
            const _DashedSeparator(),
            _ReceiptRow(label: 'Receipt no.', value: receipt.receiptNumber),
          ],
        ),
      ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  const _ReceiptRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final style = AppTypography.body.copyWith(
        fontSize: 17,
        fontWeight: FontWeight.w800,
        height: 1.4,
      );
      final content = Text(value, softWrap: true, style: style);
      if (constraints.maxWidth < 260 ||
          MediaQuery.textScalerOf(context).scale(17) > 24) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: style),
            const SizedBox(height: 4),
            content,
          ],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: style),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              softWrap: true,
              style: style,
            ),
          ),
        ],
      );
    },
  );
}

class _DashedSeparator extends StatelessWidget {
  const _DashedSeparator();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 10),
    child: SizedBox(height: 1.5, child: CustomPaint(painter: _DashPainter())),
  );
}

class _DashPainter extends CustomPainter {
  const _DashPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.ink
      ..strokeWidth = 1.5;
    for (double x = 0; x < size.width; x += 10) {
      canvas.drawLine(
        Offset(x, size.height / 2),
        Offset(math.min(x + 6, size.width), size.height / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashPainter oldDelegate) => false;
}

class ReceiptPaperPainter extends CustomPainter {
  const ReceiptPaperPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const border = NeoTokens.borderWidth;
    final rect = Rect.fromLTRB(
      border / 2,
      border / 2,
      size.width - NeoTokens.shadowOffset - border / 2,
      size.height - NeoTokens.shadowOffset - border / 2,
    );
    const radius = NeoTokens.radius;
    const tear = 9.0;
    final path = Path()
      ..moveTo(rect.left + radius, rect.top)
      ..lineTo(rect.right - radius, rect.top)
      ..quadraticBezierTo(rect.right, rect.top, rect.right, rect.top + radius)
      ..lineTo(rect.right, rect.bottom - tear);
    final teeth = math.max(1, (rect.width / 24).round());
    for (var step = 1; step <= teeth * 2; step++) {
      path.lineTo(
        rect.right - rect.width * step / (teeth * 2),
        step.isOdd ? rect.bottom : rect.bottom - tear,
      );
    }
    path
      ..lineTo(rect.left, rect.top + radius)
      ..quadraticBezierTo(rect.left, rect.top, rect.left + radius, rect.top)
      ..close();
    canvas.drawPath(
      path.shift(const Offset(NeoTokens.shadowOffset, NeoTokens.shadowOffset)),
      Paint()..color = AppColors.ink,
    );
    canvas.drawPath(path, Paint()..color = AppColors.white);
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = border
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(ReceiptPaperPainter oldDelegate) => false;
}
