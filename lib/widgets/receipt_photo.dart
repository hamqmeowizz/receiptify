import 'dart:io';

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../models/receipt_image.dart';

/// Reports rendering failures once, after the frame, instead of showing a raw
/// platform exception. The source file is never modified or deleted.
class ReceiptPhoto extends StatefulWidget {
  const ReceiptPhoto({
    super.key,
    required this.image,
    required this.onLoadFailed,
  });

  final ReceiptImage image;
  final VoidCallback onLoadFailed;

  @override
  State<ReceiptPhoto> createState() => _ReceiptPhotoState();
}

class _ReceiptPhotoState extends State<ReceiptPhoto> {
  bool _reportedFailure = false;

  @override
  void didUpdateWidget(ReceiptPhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.image != widget.image) _reportedFailure = false;
  }

  @override
  Widget build(BuildContext context) {
    return Image.file(
      File(widget.image.localPath),
      fit: BoxFit.contain,
      semanticLabel: 'Selected receipt image',
      errorBuilder: (context, error, stackTrace) {
        if (!_reportedFailure) {
          _reportedFailure = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) widget.onLoadFailed();
          });
        }
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'We couldn’t display this photo.',
              textAlign: TextAlign.center,
              style: AppTypography.body.copyWith(color: AppColors.ivory),
            ),
          ),
        );
      },
    );
  }
}
