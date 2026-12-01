import 'package:flutter/material.dart';

/// Gradient canvas used behind screens (client "Clear Sight" look).
///
/// Light: ice-blue gradient. Dark: deep-navy gradient sampled from the
/// Figma v2 dark frames (top #132A44 → bottom #0F1B2A).
/// Opaque, so route transitions never show the previous page through it.
class RxBackdrop extends StatelessWidget {
  final Widget child;

  const RxBackdrop({super.key, required this.child});

  static const LinearGradient gradient = lightGradient;

  static const LinearGradient lightGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFCBE7F8), Color(0xFFE6F2FB), Color(0xFFF4F9FD)],
    stops: [0.0, 0.38, 0.75],
  );

  static const LinearGradient darkGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF132A44), Color(0xFF101F31), Color(0xFF0F1B2A)],
    stops: [0.0, 0.38, 0.75],
  );

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: isDark ? darkGradient : lightGradient,
      ),
      child: child,
    );
  }
}
