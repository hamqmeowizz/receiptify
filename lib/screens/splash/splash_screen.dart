import 'package:flutter/material.dart';

import '../../core/constants/app_assets.dart';
import '../../core/constants/design_tokens.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.onCompleted});

  final VoidCallback onCompleted;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: MotionTokens.splashEntrance,
  )..addStatusListener(_onAnimationStatus);

  // A small, single overshoot rather than a repeated bounce.
  late final Animation<double> _mascotScale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 0.92,
        end: 1.02,
      ).chain(CurveTween(curve: Curves.easeOutCubic)),
      weight: 65,
    ),
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 1.02,
        end: 1,
      ).chain(CurveTween(curve: Curves.easeInOut)),
      weight: 35,
    ),
  ]).animate(_controller);

  late final Animation<double> _wordmarkOpacity = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.12, 0.9, curve: Curves.easeOut),
  );
  late final Animation<Offset> _wordmarkSlide =
      Tween<Offset>(begin: const Offset(0, 0.18), end: Offset.zero).animate(
        CurvedAnimation(
          parent: _controller,
          curve: const Interval(0.12, 1, curve: Curves.easeOutCubic),
        ),
      );

  bool _precacheStarted = false;
  bool _assetReady = false;
  bool _completed = false;
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (!_precacheStarted) {
      _precacheStarted = true;
      // Start as soon as the real asset is decoded; no loading timer or delay.
      precacheImage(const AssetImage(AppAssets.runningMascot), context).then((
        _,
      ) {
        if (!mounted || _completed) return;
        _assetReady = true;
        _startOrFinish();
      });
    } else if (_assetReady && _reduceMotion) {
      // Accessibility may change while the entrance is running.
      _startOrFinish();
    }
  }

  void _startOrFinish() {
    if (_completed) return;
    if (_reduceMotion) {
      _controller.stop();
      _controller.value = 1;
      _finishAfterFrame();
    } else if (!_controller.isAnimating) {
      _controller.forward();
    }
  }

  void _onAnimationStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) _finishAfterFrame();
  }

  void _finishAfterFrame() {
    if (_completed) return;
    _completed = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onCompleted();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lime,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: NeoTokens.maxContentWidth,
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SizedBox(
                    width: constraints.maxWidth,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: SizedBox(
                        width: constraints.maxWidth,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ScaleTransition(
                              key: const ValueKey('splash-mascot-scale'),
                              scale: _reduceMotion
                                  ? const AlwaysStoppedAnimation(1.0)
                                  : _mascotScale,
                              child: Image.asset(
                                AppAssets.runningMascot,
                                key: const ValueKey('splash-mascot'),
                                fit: BoxFit.contain,
                                excludeFromSemantics: true,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xl),
                            FadeTransition(
                              key: const ValueKey('splash-wordmark-fade'),
                              opacity: _reduceMotion
                                  ? const AlwaysStoppedAnimation(1.0)
                                  : _wordmarkOpacity,
                              child: SlideTransition(
                                position: _reduceMotion
                                    ? const AlwaysStoppedAnimation(Offset.zero)
                                    : _wordmarkSlide,
                                child: Semantics(
                                  header: true,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Padding(
                                      padding: const EdgeInsets.only(right: 6),
                                      child: Text(
                                        'Receiptify',
                                        style: AppTypography.wordmark.copyWith(
                                          fontSize: 60,
                                        ),
                                      ),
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
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
