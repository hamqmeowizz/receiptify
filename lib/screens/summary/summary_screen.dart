import 'package:flutter/material.dart';

import '../../core/constants/app_assets.dart';
import '../../core/constants/design_tokens.dart';
import '../../core/theme/app_theme.dart';
import '../../models/receipt_data.dart';
import '../../widgets/information_banner.dart';
import '../../widgets/neo_button.dart';
import '../../widgets/neo_icon_button.dart';
import '../../widgets/receipt_summary_card.dart';
import '../../widgets/receiptify_icon.dart';

class SummaryScreen extends StatefulWidget {
  SummaryScreen({super.key, required this.session})
    : assert(session.confirmed != null);

  final ReceiptReviewSession session;

  @override
  State<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends State<SummaryScreen>
    with SingleTickerProviderStateMixin {
  late final ConfirmedReceipt _receipt = widget.session.confirmed!;
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: MotionTokens.summaryEntrance,
  );
  late final Animation<double> _mascotScale = Tween(begin: 0.93, end: 1.0)
      .chain(
        CurveTween(curve: const Interval(0, 0.75, curve: Curves.easeOutBack)),
      )
      .animate(_entrance);
  late final Animation<double> _cardOpacity = CurveTween(
    curve: const Interval(0.15, 1, curve: Curves.easeOut),
  ).animate(_entrance);
  late final Animation<Offset> _cardOffset =
      Tween(begin: const Offset(0, 0.035), end: Offset.zero)
          .chain(
            CurveTween(
              curve: const Interval(0.15, 1, curve: Curves.easeOutCubic),
            ),
          )
          .animate(_entrance);
  bool _returningHome = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _entrance.stop();
      _entrance.value = 1;
    } else if (!TickerMode.valuesOf(context).enabled) {
      _entrance.stop();
    } else if (!_entrance.isCompleted && !_entrance.isAnimating) {
      _entrance.forward();
    }
  }

  void _scanAnother() {
    if (_returningHome || ModalRoute.of(context)?.isCurrent != true) return;
    _returningHome = true;
    widget.session.clear();
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion(
    value: AppTheme.contentOverlay,
    child: Scaffold(
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxHeight < 700;
            final mascotHeight =
                (constraints.maxHeight * (compact ? 0.20 : 0.22)).clamp(
                  90.0,
                  190.0,
                );
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: NeoTokens.maxContentWidth,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          key: const ValueKey('summary-scroll'),
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  NeoIconButton(
                                    tooltip: 'Back to Review details',
                                    icon: const ReceiptifyIcon(
                                      ReceiptifyIconData.back,
                                    ),
                                    onPressed: () => Navigator.pop(context),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Semantics(
                                      header: true,
                                      child: Text(
                                        'Summary',
                                        style: AppTypography.wordmark.copyWith(
                                          fontSize: 40,
                                          letterSpacing: -1.5,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Center(
                                child: ScaleTransition(
                                  key: const ValueKey(
                                    'success-mascot-entrance',
                                  ),
                                  scale: _mascotScale,
                                  child: Image.asset(
                                    AppAssets.successMascot,
                                    key: const ValueKey('success-mascot'),
                                    height: mascotHeight,
                                    fit: BoxFit.contain,
                                    excludeFromSemantics: true,
                                    filterQuality: FilterQuality.medium,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              InformationBanner(
                                message: 'Details confirmed',
                                icon: const ReceiptifyIcon(
                                  ReceiptifyIconData.checkCircle,
                                ),
                                textStyle: AppTypography.wordmark.copyWith(
                                  fontSize: 22,
                                  letterSpacing: -0.6,
                                ),
                              ),
                              const SizedBox(height: 12),
                              FadeTransition(
                                opacity: _cardOpacity,
                                child: SlideTransition(
                                  position: _cardOffset,
                                  child: ReceiptSummaryCard(receipt: _receipt),
                                ),
                              ),
                              if (widget.session.isMock)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(
                                    'Mock data',
                                    textAlign: TextAlign.right,
                                    style: AppTypography.body.copyWith(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: compact ? 16 : 20),
                      PrimaryButton(
                        label: 'Scan another receipt',
                        icon: const ReceiptifyIcon(ReceiptifyIconData.camera),
                        onPressed: _scanAnother,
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
