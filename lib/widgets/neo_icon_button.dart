import 'package:flutter/material.dart';

import 'neo_button.dart';

class NeoIconButton extends StatelessWidget {
  const NeoIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final Widget icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      excludeFromSemantics: true,
      child: NeoPressable(
        semanticLabel: tooltip,
        onPressed: onPressed,
        radius: 12,
        child: SizedBox.square(dimension: 48, child: Center(child: icon)),
      ),
    );
  }
}
