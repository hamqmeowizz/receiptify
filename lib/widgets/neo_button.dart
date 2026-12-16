import 'package:flutter/material.dart';

import '../core/constants/design_tokens.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import 'neo_container.dart';

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    this.icon,
    required this.onPressed,
    this.labelStyle,
  });

  final String label;
  final Widget? icon;
  final TextStyle? labelStyle;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => _LabelledButton(
    label: label,
    icon: icon,
    onPressed: onPressed,
    color: AppColors.lime,
    labelStyle: labelStyle,
  );
}

class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.labelStyle,
    this.iconTrailing = false,
    this.minHeight = 64,
  });

  final String label;
  final Widget icon;
  final VoidCallback? onPressed;
  final TextStyle? labelStyle;
  final bool iconTrailing;
  final double minHeight;

  @override
  Widget build(BuildContext context) => _LabelledButton(
    label: label,
    icon: icon,
    onPressed: onPressed,
    color: AppColors.ivory,
    labelStyle: labelStyle,
    iconTrailing: iconTrailing,
    minHeight: minHeight,
  );
}

class _LabelledButton extends StatelessWidget {
  const _LabelledButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    required this.color,
    this.labelStyle,
    this.iconTrailing = false,
    this.minHeight = 64,
  });

  final String label;
  final Widget? icon;
  final VoidCallback? onPressed;
  final Color color;
  final TextStyle? labelStyle;
  final bool iconTrailing;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    return NeoPressable(
      semanticLabel: label,
      onPressed: onPressed,
      color: color,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: minHeight),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null && !iconTrailing) ...[
                ExcludeSemantics(child: icon!),
                const SizedBox(width: AppSpacing.lg),
              ],
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: labelStyle ?? AppTypography.button,
                ),
              ),
              if (icon != null && iconTrailing) ...[
                const SizedBox(width: AppSpacing.lg),
                ExcludeSemantics(child: icon!),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Moves the face towards a stationary shadow on touch or keyboard activation.
/// InkWell also provides focus, activation, and cancellation handling.
class NeoPressable extends StatefulWidget {
  const NeoPressable({
    super.key,
    required this.child,
    required this.onPressed,
    required this.semanticLabel,
    this.color = AppColors.ivory,
    this.radius = NeoTokens.radius,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final String semanticLabel;
  final Color color;
  final double radius;

  @override
  State<NeoPressable> createState() => _NeoPressableState();
}

class _NeoPressableState extends State<NeoPressable> {
  bool _pressed = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      enabled: widget.onPressed != null,
      onTap: widget.onPressed,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(
          right: NeoTokens.shadowOffset,
          bottom: NeoTokens.shadowOffset,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            boxShadow: const [
              BoxShadow(
                color: AppColors.ink,
                offset: Offset(NeoTokens.shadowOffset, NeoTokens.shadowOffset),
                blurRadius: 0,
              ),
            ],
          ),
          child: AnimatedContainer(
            duration: reduceMotion ? Duration.zero : NeoTokens.pressDuration,
            transform: Matrix4.translationValues(
              _pressed ? NeoTokens.shadowOffset : 0,
              _pressed ? NeoTokens.shadowOffset : 0,
              0,
            ),
            child: NeoContainer(
              color: widget.color,
              radius: widget.radius,
              showShadow: false,
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(widget.radius),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: widget.onPressed,
                  onHighlightChanged: (value) =>
                      setState(() => _pressed = value),
                  onFocusChange: (value) => setState(() => _focused = value),
                  borderRadius: BorderRadius.circular(widget.radius),
                  splashFactory: NoSplash.splashFactory,
                  highlightColor: Colors.transparent,
                  hoverColor: AppColors.ink.withValues(alpha: 0.04),
                  focusColor: AppColors.ink.withValues(alpha: 0.12),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(widget.radius - 3),
                      border: _focused
                          ? Border.all(color: AppColors.ink, width: 2)
                          : null,
                    ),
                    child: Opacity(
                      opacity: widget.onPressed == null ? 0.55 : 1,
                      child: widget.child,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
