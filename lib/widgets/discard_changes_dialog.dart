import 'package:flutter/material.dart';

import '../core/constants/design_tokens.dart';
import '../core/theme/app_theme.dart';
import 'neo_button.dart';
import 'neo_container.dart';
import 'receiptify_icon.dart';

Future<bool> showDiscardChangesDialog(
  BuildContext context, {
  String message = 'Your changes to this receipt will be lost.',
}) async =>
    await showDialog<bool>(
      context: context,
      animationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: NeoTokens.maxContentWidth,
          ),
          child: NeoContainer(
            padding: const EdgeInsets.all(20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Discard changes?',
                    style: AppTypography.heading.copyWith(fontSize: 26),
                  ),
                  const SizedBox(height: 12),
                  Text(message, style: AppTypography.body),
                  const SizedBox(height: 24),
                  PrimaryButton(
                    label: 'Keep editing',
                    onPressed: () => Navigator.pop(dialogContext, false),
                  ),
                  const SizedBox(height: 12),
                  SecondaryButton(
                    label: 'Discard changes',
                    icon: const ReceiptifyIcon(ReceiptifyIconData.close),
                    onPressed: () => Navigator.pop(dialogContext, true),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ) ??
    false;
