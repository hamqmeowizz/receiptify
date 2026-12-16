import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/constants/design_tokens.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import 'receiptify_icon.dart';

class ReceiptFormField extends StatelessWidget {
  const ReceiptFormField({
    super.key,
    required this.label,
    required this.placeholder,
    required this.controller,
    required this.focusNode,
    required this.missing,
    this.message,
    this.keyboardType,
    this.inputFormatters,
    this.onTap,
    this.suffixIcon,
    required this.onSubmitted,
    this.textInputAction = TextInputAction.next,
    this.obscureText = false,
    this.isSecret = false,
  });

  final String label;
  final String placeholder;
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool missing;
  final String? message;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final VoidCallback? onTap;
  final Widget? suffixIcon;
  final VoidCallback onSubmitted;
  final TextInputAction textInputAction;
  final bool obscureText;
  final bool isSecret;

  @override
  Widget build(BuildContext context) {
    final invalid = !missing && message != null;
    final color = missing
        ? AppColors.amber
        : invalid
        ? AppColors.error
        : AppColors.ink;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color, width: NeoTokens.borderWidth),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: ExcludeSemantics(
                child: Text(
                  label,
                  style: AppTypography.body.copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
              ),
            ),
            if (message != null)
              Semantics(
                label: missing ? '$label is missing' : '$label is invalid',
                child: const ReceiptifyIcon(
                  ReceiptifyIconData.warning,
                  size: 18,
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Semantics(
          label: label,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: TextField(
              controller: controller,
              obscureText: obscureText,
              autocorrect: !isSecret,
              enableSuggestions: !isSecret,
              enableIMEPersonalizedLearning: !isSecret,
              focusNode: focusNode,
              keyboardType: keyboardType,
              inputFormatters: inputFormatters,
              textInputAction: textInputAction,
              onSubmitted: (_) => onSubmitted(),
              onTap: onTap,
              scrollPadding: const EdgeInsets.all(32),
              style: AppTypography.body.copyWith(
                fontSize: 18,
                height: 1.2,
                fontWeight: FontWeight.w500,
              ),
              decoration: InputDecoration(
                isDense: true,
                hintText: placeholder,
                hintStyle: AppTypography.body.copyWith(
                  fontSize: 17,
                  color: AppColors.ink.withValues(alpha: 0.55),
                ),
                filled: true,
                fillColor: missing
                    ? AppColors.amberSurface
                    : invalid
                    ? AppColors.errorSurface
                    : AppColors.white,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                border: border,
                enabledBorder: border,
                focusedBorder: border.copyWith(
                  borderSide: BorderSide(color: color, width: 3),
                ),
                suffixIcon: suffixIcon,
              ),
            ),
          ),
        ),
        if (message != null)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 2),
            child: Text(
              message!,
              style: AppTypography.body.copyWith(
                fontSize: 14,
                height: 1.3,
                fontWeight: FontWeight.w700,
                color: missing ? AppColors.amberText : AppColors.error,
              ),
            ),
          ),
      ],
    );
  }
}
