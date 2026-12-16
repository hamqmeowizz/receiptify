import 'package:flutter/material.dart';

import '../core/constants/app_assets.dart';

class MascotIllustration extends StatefulWidget {
  const MascotIllustration({
    super.key,
    this.asset = AppAssets.runningMascot,
    this.imageKey = const ValueKey('running-mascot'),
  });

  final String asset;
  final Key imageKey;

  @override
  State<MascotIllustration> createState() => _MascotIllustrationState();
}

class _MascotIllustrationState extends State<MascotIllustration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );
  late final Animation<double> _float = Tween<double>(
    begin: 2,
    end: -3,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled) {
      _controller.stop();
      _controller.value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _float,
      builder: (context, child) =>
          Transform.translate(offset: Offset(0, _float.value), child: child),
      child: Image.asset(
        widget.asset,
        key: widget.imageKey,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
        filterQuality: FilterQuality.medium,
      ),
    );
  }
}
