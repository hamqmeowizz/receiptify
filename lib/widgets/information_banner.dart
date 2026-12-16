import 'package:flutter/material.dart';

import '../core/constants/design_tokens.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import 'receiptify_icon.dart';

class InformationBanner extends StatelessWidget {
  const InformationBanner({
    super.key,
    required this.message,
    this.icon = const ReceiptifyIcon(ReceiptifyIconData.lightbulb, size: 32),
    this.textStyle,
  });

  final String message;
  final Widget icon;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.warning,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              icon,
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  message,
                  style:
                      textStyle ??
                      AppTypography.body.copyWith(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
