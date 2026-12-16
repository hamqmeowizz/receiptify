import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/constants/design_tokens.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/receipt_route.dart';
import '../../models/receipt_image.dart';
import '../../models/receipt_data.dart';
import '../../models/receipt_processing_failure.dart';
import '../../models/receipt_image_failure.dart';
import '../../services/receipt_image_service.dart';
import '../../services/receipt_processing_service.dart';
import '../../widgets/neo_button.dart';
import '../../widgets/neo_icon_button.dart';
import '../../widgets/receipt_error_dialog.dart';
import '../../widgets/receipt_photo.dart';
import '../../widgets/receiptify_icon.dart';
import 'receipt_image_viewer.dart';
import '../processing/processing_screen.dart';
import '../errors/processing_error_screen.dart';

class PreviewScreen extends StatefulWidget {
  const PreviewScreen({
    super.key,
    required this.image,
    required this.imageService,
    this.processingService = const MockReceiptProcessingService(),
  });

  final ReceiptImage image;
  final ReceiptImageService imageService;
  final ReceiptProcessingService processingService;

  @override
  State<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends State<PreviewScreen> {
  late ReceiptImage _image = widget.image;
  bool _busy = false;
  bool _imageUsable = true;
  bool _viewerOpen = false;
  bool _extracting = false;
  // This selected image owns its in-memory Review/Summary session.
  ReceiptReviewSession? _reviewSession;

  ReceiptReviewSession? get reviewSession => _reviewSession;

  @override
  void dispose() {
    _reviewSession?.clear();
    _reviewSession = null;
    // Drop only this scan's decoded image. Picker cache remains OS-managed;
    // neither gallery originals nor paths received from callers are deleted.
    unawaited(FileImage(File(_image.localPath)).evict());
    super.dispose();
  }

  Future<void> _replace(ReceiptImageSource source) async {
    if (_busy || _extracting) return;
    setState(() => _busy = true);
    ReceiptImageSource? retry;
    try {
      final replacement = await widget.imageService.pick(source);
      if (mounted && replacement != null) {
        setState(() {
          _image = replacement;
          _reviewSession = null;
          _imageUsable = true;
        });
      }
    } on ReceiptImageFailure catch (failure) {
      if (mounted) retry = await showReceiptImageError(context, failure);
    } catch (_) {
      if (mounted) {
        retry = await showReceiptImageError(
          context,
          ReceiptImageFailure(
            ReceiptImageFailureKind.unexpected,
            source: source,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (retry != null && mounted) await _replace(retry);
  }

  Future<void> _onImageLoadFailed() async {
    if (!_imageUsable || !mounted) return;
    setState(() => _imageUsable = false);
    final retry = await showReceiptImageError(
      context,
      ReceiptImageFailure(
        ReceiptImageFailureKind.loadingFailed,
        source: _image.source,
      ),
    );
    if (retry != null && mounted) await _replace(retry);
  }

  Future<void> _openViewer() async {
    if (_viewerOpen || !_imageUsable || _busy || _extracting) return;
    _viewerOpen = true;
    final source = await Navigator.of(context).push<ReceiptImageSource>(
      receiptRoute(
        context,
        ReceiptImageViewer(image: _image),
        '/receipt-image',
      ),
    );
    _viewerOpen = false;
    if (mounted && source != null) await _replace(source);
  }

  Future<void> _extract() async {
    if (_busy ||
        _extracting ||
        !_imageUsable ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    setState(() => _extracting = true);
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    ProcessingResult? result;
    ReceiptProcessingOutcome? failure;
    try {
      result = await Navigator.of(context).push<ProcessingResult>(
        receiptRoute(
          context,
          ProcessingScreen(
            image: _image,
            processingService: widget.processingService,
            onReviewCreated: (session) => _reviewSession = session,
            onFailure: (outcome) => failure = outcome,
          ),
          '/processing',
        ),
      );
    } finally {
      if (mounted) setState(() => _extracting = false);
    }
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    if (result == ProcessingResult.failed) {
      final action = await Navigator.of(context).push<ProcessingErrorAction>(
        receiptRoute<ProcessingErrorAction>(
          context,
          ProcessingErrorScreen(
            image: _image,
            failure:
                failure?.failure ?? ReceiptProcessingFailure.invalidResponse,
            isMock: failure?.isMock ?? false,
          ),
          '/processing-error',
        ),
      );
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      if (action == ProcessingErrorAction.retry) {
        await _extract();
      } else if (action == ProcessingErrorAction.changePhoto) {
        await _replace(ReceiptImageSource.gallery);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion(
      value: AppTheme.contentOverlay,
      child: Scaffold(
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final shortScreen = constraints.maxHeight < 700;
              final sectionGap = shortScreen ? AppSpacing.lg : AppSpacing.xl;
              return SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(20, shortScreen ? 16 : 20, 20, 24),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: NeoTokens.maxContentWidth,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            NeoIconButton(
                              tooltip: 'Back to Home',
                              icon: const ReceiptifyIcon(
                                ReceiptifyIconData.back,
                              ),
                              onPressed: () => Navigator.pop(context),
                            ),
                            const SizedBox(width: AppSpacing.lg),
                            Expanded(
                              child: Semantics(
                                header: true,
                                child: Text(
                                  'Preview',
                                  style: AppTypography.wordmark.copyWith(
                                    fontSize: 36,
                                    letterSpacing: -1.2,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: sectionGap),
                        SizedBox(
                          height:
                              (constraints.maxHeight *
                                      (shortScreen ? 0.42 : 0.46))
                                  .clamp(shortScreen ? 200.0 : 240.0, 420.0),
                          child: NeoPressable(
                            semanticLabel: 'Enlarge receipt image',
                            color: AppColors.ink,
                            radius: NeoTokens.heroRadius,
                            onPressed: _imageUsable && !_busy && !_extracting
                                ? _openViewer
                                : null,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(
                                NeoTokens.heroRadius - 3,
                              ),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.all(
                                      AppSpacing.md,
                                    ),
                                    child: ReceiptPhoto(
                                      key: ObjectKey(_image),
                                      image: _image,
                                      onLoadFailed: _onImageLoadFailed,
                                    ),
                                  ),
                                  const IgnorePointer(
                                    child: CustomPaint(
                                      painter: _ScanCornersPainter(),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: sectionGap),
                        Text(
                          'Is everything in focus?',
                          textAlign: TextAlign.center,
                          style: AppTypography.heading.copyWith(
                            fontSize: 24,
                            letterSpacing: -0.8,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Make sure the entire receipt is visible.',
                          textAlign: TextAlign.center,
                          style: AppTypography.body.copyWith(fontSize: 16),
                        ),
                        SizedBox(height: sectionGap),
                        PrimaryButton(
                          label: 'Extract details',
                          icon: const ReceiptifyIcon(ReceiptifyIconData.scan),
                          onPressed: _busy || _extracting || !_imageUsable
                              ? null
                              : _extract,
                        ),
                        SizedBox(
                          height: shortScreen ? AppSpacing.md : AppSpacing.lg,
                        ),
                        SecondaryButton(
                          label: _image.source == ReceiptImageSource.camera
                              ? 'Retake photo'
                              : 'Change photo',
                          icon: const ReceiptifyIcon(
                            ReceiptifyIconData.refresh,
                          ),
                          onPressed: _busy || _extracting
                              ? null
                              : () => _replace(_image.source),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ScanCornersPainter extends CustomPainter {
  const _ScanCornersPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.lime
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.square
      ..strokeJoin = StrokeJoin.round;
    final rect = (Offset.zero & size).deflate(18);
    const arm = 24.0;
    for (final (corner, xDirection, yDirection) in [
      (rect.topLeft, 1, 1),
      (rect.topRight, -1, 1),
      (rect.bottomLeft, 1, -1),
      (rect.bottomRight, -1, -1),
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(corner.dx + arm * xDirection, corner.dy)
          ..lineTo(corner.dx, corner.dy)
          ..lineTo(corner.dx, corner.dy + arm * yDirection),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_ScanCornersPainter oldDelegate) => false;
}
