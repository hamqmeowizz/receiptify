import 'package:flutter/material.dart';

import '../core/constants/design_tokens.dart';
import '../core/theme/app_theme.dart';
import '../models/receipt_image.dart';
import '../models/receipt_image_failure.dart';
import 'neo_button.dart';
import 'neo_container.dart';
import 'receiptify_icon.dart';

Future<ReceiptImageSource?> showReceiptImageError(
  BuildContext context,
  ReceiptImageFailure failure,
) {
  final (title, message) = switch (failure.kind) {
    ReceiptImageFailureKind.cameraDenied => (
      'Camera access is off',
      'Allow camera access for Receiptify in your device settings, then try again. You can also choose a photo from your gallery.',
    ),
    ReceiptImageFailureKind.photosDenied => (
      'Photo access is off',
      'Allow photo access for Receiptify in your device settings, or take a new photo instead.',
    ),
    ReceiptImageFailureKind.cameraUnavailable => (
      'Camera unavailable',
      'We couldn’t open a camera on this device. You can choose a receipt photo from your gallery instead.',
    ),
    ReceiptImageFailureKind.invalidImage => (
      'Can’t read this image',
      'This photo may be incomplete or in an unsupported format. Try a JPEG, PNG, or another supported photo.',
    ),
    ReceiptImageFailureKind.loadingFailed => (
      'Photo couldn’t load',
      'The selected photo is no longer available. Choose it again or try another receipt photo.',
    ),
    ReceiptImageFailureKind.unexpected => (
      'Couldn’t open the photo',
      'Something interrupted the image picker. Please try again.',
    ),
  };
  final retrySource = switch (failure.kind) {
    ReceiptImageFailureKind.cameraDenied ||
    ReceiptImageFailureKind.cameraUnavailable => ReceiptImageSource.gallery,
    ReceiptImageFailureKind.photosDenied => ReceiptImageSource.camera,
    _ => failure.source,
  };
  final retryLabel = switch (failure.kind) {
    ReceiptImageFailureKind.cameraDenied ||
    ReceiptImageFailureKind.cameraUnavailable => 'Choose from gallery',
    ReceiptImageFailureKind.photosDenied => 'Take photo',
    ReceiptImageFailureKind.unexpected => 'Try again',
    _ =>
      retrySource == ReceiptImageSource.camera
          ? 'Retake photo'
          : 'Choose another photo',
  };
  return showDialog<ReceiptImageSource>(
    context: context,
    animationStyle: MediaQuery.disableAnimationsOf(context)
        ? AnimationStyle.noAnimation
        : null,
    builder: (dialogContext) => Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(AppSpacing.xxl),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: NeoTokens.maxContentWidth),
        child: NeoContainer(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: ReceiptifyIcon(ReceiptifyIconData.warning, size: 36),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  title,
                  style: AppTypography.heading.copyWith(fontSize: 25),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(message, style: AppTypography.body.copyWith(fontSize: 16)),
                const SizedBox(height: AppSpacing.xl),
                PrimaryButton(
                  label: retryLabel,
                  icon: ReceiptifyIcon(
                    retrySource == ReceiptImageSource.camera
                        ? ReceiptifyIconData.camera
                        : ReceiptifyIconData.gallery,
                  ),
                  onPressed: () => Navigator.pop(dialogContext, retrySource),
                ),
                const SizedBox(height: AppSpacing.md),
                SecondaryButton(
                  label: 'Close',
                  icon: const ReceiptifyIcon(ReceiptifyIconData.close),
                  onPressed: () => Navigator.pop(dialogContext),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
