import 'package:flutter/material.dart';

/// A short fade that becomes an immediate route change for reduced motion.
Route<T> receiptRoute<T>(BuildContext context, Widget screen, String name) {
  final duration = MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : const Duration(milliseconds: 180);
  return PageRouteBuilder<T>(
    settings: RouteSettings(name: name),
    transitionDuration: duration,
    reverseTransitionDuration: duration,
    pageBuilder: (_, _, _) => screen,
    transitionsBuilder: (_, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
  );
}
