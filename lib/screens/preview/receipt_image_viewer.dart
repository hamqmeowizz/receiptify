import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/design_tokens.dart';
import '../../core/theme/app_colors.dart';
import '../../models/receipt_image.dart';
import '../../models/receipt_image_failure.dart';
import '../../widgets/neo_icon_button.dart';
import '../../widgets/receipt_error_dialog.dart';
import '../../widgets/receipt_photo.dart';
import '../../widgets/receiptify_icon.dart';

class ReceiptImageViewer extends StatefulWidget {
  const ReceiptImageViewer({super.key, required this.image});

  final ReceiptImage image;

  @override
  State<ReceiptImageViewer> createState() => _ReceiptImageViewerState();
}

class _ReceiptImageViewerState extends State<ReceiptImageViewer> {
  final TransformationController _transformation = TransformationController();
  Offset _doubleTapPosition = Offset.zero;
  ReceiptImage get image => widget.image;

  void _toggleZoom() {
    if (_transformation.value.getMaxScaleOnAxis() > 1) {
      _transformation.value = Matrix4.identity();
    } else {
      const scale = 2.5;
      _transformation.value = Matrix4.diagonal3Values(scale, scale, 1)
        ..setTranslationRaw(
          (1 - scale) * _doubleTapPosition.dx,
          (1 - scale) * _doubleTapPosition.dy,
          0,
        );
    }
  }

  @override
  void dispose() {
    _transformation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        systemNavigationBarColor: AppColors.ink,
      ),
      child: Scaffold(
        backgroundColor: AppColors.ink,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: NeoIconButton(
                    tooltip: 'Close image viewer',
                    icon: const ReceiptifyIcon(ReceiptifyIconData.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  onDoubleTapDown: (details) =>
                      _doubleTapPosition = details.localPosition,
                  onDoubleTap: _toggleZoom,
                  child: InteractiveViewer(
                    key: const ValueKey('receipt-zoom'),
                    transformationController: _transformation,
                    minScale: 1,
                    maxScale: 6,
                    boundaryMargin: const EdgeInsets.all(80),
                    child: SizedBox.expand(
                      child: ReceiptPhoto(
                        image: image,
                        onLoadFailed: () async {
                          final source = await showReceiptImageError(
                            context,
                            ReceiptImageFailure(
                              ReceiptImageFailureKind.loadingFailed,
                              source: image.source,
                            ),
                          );
                          if (context.mounted && source != null) {
                            Navigator.pop(context, source);
                          }
                        },
                      ),
                    ),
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
