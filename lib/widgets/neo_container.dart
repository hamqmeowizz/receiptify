import 'package:flutter/material.dart';

import '../core/constants/design_tokens.dart';
import '../core/theme/app_colors.dart';

/// A flat, outlined surface with a solid, unblurred offset shadow.
class NeoContainer extends StatelessWidget {
  const NeoContainer({
    super.key,
    required this.child,
    this.color = AppColors.ivory,
    this.radius = NeoTokens.radius,
    this.padding = EdgeInsets.zero,
    this.showShadow = true,
  });

  final Widget child;
  final Color color;
  final double radius;
  final EdgeInsetsGeometry padding;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: AppColors.ink, width: NeoTokens.borderWidth),
        boxShadow: showShadow
            ? const [
                BoxShadow(
                  color: AppColors.ink,
                  offset: Offset(
                    NeoTokens.shadowOffset,
                    NeoTokens.shadowOffset,
                  ),
                  blurRadius: 0,
                ),
              ]
            : null,
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}
