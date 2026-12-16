import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/constants/design_tokens.dart';
import '../../core/theme/app_theme.dart';
import '../../models/receipt_image.dart';
import '../../models/receipt_data.dart';
import '../../core/theme/receipt_route.dart';
import '../review/review_details_screen.dart';
import '../../services/receipt_processing_service.dart';
import '../../widgets/neo_button.dart';
import '../../widgets/receipt_scanning_illustration.dart';
import '../../widgets/receiptify_icon.dart';

class ProcessingScreen extends StatefulWidget {
  const ProcessingScreen({
    super.key,
    required this.image,
    required this.processingService,
    this.onReviewCreated,
    this.onFailure,
  });

  final ReceiptImage image;
  final ReceiptProcessingService processingService;
  final ValueChanged<ReceiptReviewSession>? onReviewCreated;
  final ValueChanged<ReceiptProcessingOutcome>? onFailure;

  @override
  State<ProcessingScreen> createState() => _ProcessingScreenState();
}

class _ProcessingScreenState extends State<ProcessingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animation = AnimationController(
    vsync: this,
    duration: MotionTokens.scanningCycle,
  );
  ReceiptProcessingOperation? _operation;
  bool _settled = false;
  bool _motionEnabled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_settled) _startProcessing();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _motionEnabled =
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled &&
        !_settled;
    if (_motionEnabled) {
      if (!_animation.isAnimating) _animation.repeat();
    } else {
      _animation.stop();
    }
  }

  Future<void> _startProcessing() async {
    try {
      final operation = widget.processingService.start(widget.image);
      _operation = operation;
      final result = await operation.result;
      _finish(result);
    } catch (_) {
      _finish(const ReceiptProcessingOutcome.failed());
    }
  }

  void _finish(ReceiptProcessingOutcome result) {
    // A cancelled operation may still complete (e.g. a future API that cannot
    // abort). It must never pop a newer route or show a stale success message.
    if (!mounted || _settled) return;
    if (ModalRoute.of(context)?.isCurrent != true) {
      _invalidate();
      return;
    }
    _settled = true;
    _animation.stop();
    final receipt = result.receipt;
    if (result.status == ProcessingResult.completed && receipt != null) {
      final session = ReceiptReviewSession(
        image: widget.image,
        extraction: receipt,
        isMock: result.isMock,
      );
      widget.onReviewCreated?.call(session);
      Navigator.of(context).pushReplacement<void, ProcessingResult>(
        receiptRoute<void>(
          context,
          ReviewDetailsScreen(session: session),
          '/review',
        ),
        result: ProcessingResult.completed,
      );
    } else {
      if (result.status == ProcessingResult.cancelled) {
        Navigator.of(context).pop(ProcessingResult.cancelled);
      } else {
        widget.onFailure?.call(
          result.status == ProcessingResult.failed
              ? result
              : const ReceiptProcessingOutcome.failed(),
        );
        Navigator.of(context).pop(ProcessingResult.failed);
      }
    }
  }

  void _invalidate() {
    if (_settled) return;
    _settled = true;
    _animation.stop();
    try {
      _operation?.cancel();
    } catch (_) {
      // UI invalidation still protects navigation if an adapter cannot abort.
    }
  }

  void _cancel() {
    if (_settled) return;
    _invalidate();
    Navigator.of(context).pop(ProcessingResult.cancelled);
  }

  @override
  void dispose() {
    _invalidate();
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<ProcessingResult>(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _invalidate();
      },
      child: AnnotatedRegion(
        value: AppTheme.contentOverlay,
        child: Scaffold(
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final shortScreen = constraints.maxHeight < 700;
                final width = (constraints.maxWidth - 40).clamp(
                  0.0,
                  NeoTokens.maxContentWidth,
                );
                final frameWidth = math.min(
                  width,
                  constraints.maxHeight * 0.46,
                );
                final sectionGap = shortScreen ? AppSpacing.lg : AppSpacing.xxl;
                return Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                  child: Align(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: NeoTokens.maxContentWidth,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: LayoutBuilder(
                              builder: (context, bodyConstraints) =>
                                  SingleChildScrollView(
                                    child: ConstrainedBox(
                                      constraints: BoxConstraints(
                                        minHeight: bodyConstraints.maxHeight,
                                      ),
                                      child: Column(
                                        mainAxisAlignment: shortScreen
                                            ? MainAxisAlignment.spaceBetween
                                            : MainAxisAlignment.spaceAround,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Padding(
                                            padding: EdgeInsets.only(
                                              bottom: sectionGap,
                                            ),
                                            child: Semantics(
                                              header: true,
                                              child: Text(
                                                'Extracting',
                                                textAlign: TextAlign.center,
                                                style: AppTypography.wordmark
                                                    .copyWith(
                                                      fontSize: (width * 0.13)
                                                          .clamp(32.0, 48.0),
                                                      letterSpacing: -1.5,
                                                    ),
                                              ),
                                            ),
                                          ),
                                          Column(
                                            children: [
                                              SizedBox(
                                                width: frameWidth,
                                                child:
                                                    ReceiptScanningIllustration(
                                                      animation: _animation,
                                                      motionEnabled:
                                                          _motionEnabled,
                                                    ),
                                              ),
                                              SizedBox(height: sectionGap),
                                              ProcessingDots(
                                                animation: _animation,
                                                motionEnabled: _motionEnabled,
                                              ),
                                              SizedBox(height: sectionGap),
                                              Semantics(
                                                liveRegion: true,
                                                child: Text(
                                                  'Reading your receipt\u2026',
                                                  textAlign: TextAlign.center,
                                                  style: AppTypography.wordmark
                                                      .copyWith(
                                                        fontSize:
                                                            (width * 0.075)
                                                                .clamp(
                                                                  22.0,
                                                                  28.0,
                                                                ),
                                                        letterSpacing: -0.8,
                                                      ),
                                                ),
                                              ),
                                              const SizedBox(
                                                height: AppSpacing.sm,
                                              ),
                                              const Text(
                                                'This may take a moment.',
                                                textAlign: TextAlign.center,
                                                style: AppTypography.body,
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                            ),
                          ),
                          SizedBox(height: sectionGap),
                          SecondaryButton(
                            label: 'Cancel',
                            labelStyle: AppTypography.button.copyWith(
                              fontStyle: FontStyle.italic,
                            ),
                            icon: const ReceiptifyIcon(
                              ReceiptifyIconData.cancel,
                            ),
                            onPressed: _cancel,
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
      ),
    );
  }
}
