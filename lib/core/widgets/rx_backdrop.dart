import 'package:flutter/material.dart';

/// Light-blue gradient canvas used behind screens (client "Clear Sight" look).
///
/// Opaque, so route transitions never show the previous page through it.
class RxBackdrop extends StatelessWidget {
  final Widget child;

  const RxBackdrop({super.key, required this.child});

  static const LinearGradient gradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFCBE7F8), Color(0xFFE6F2FB), Color(0xFFF4F9FD)],
    stops: [0.0, 0.38, 0.75],
  );

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: gradient),
      child: child,
    );
  }
}
