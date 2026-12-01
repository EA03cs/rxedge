import 'package:flutter/material.dart';

/// Soft blue "sky" wash used behind the v2 Login and Profile screens.
/// Matches the Figma v2 frames: a blue top that fades to the page colour,
/// with a lighter wash drifting in from the right.
class V2SkyBackground extends StatelessWidget {
  const V2SkyBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // Light: soft blue sky. Dark: deep navy sampled from the Figma v2 dark
    // frames (gradient top #132A44 over the #0F1B2A canvas).
    const skyLight = Color(0xFFBDE2F9);
    const skyDark = Color(0xFF132A44);
    final sky = isDark ? skyDark : skyLight;
    final wash = isDark ? const Color(0xFF1B3A5C) : Colors.white;
    return IgnorePointer(
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 340,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.28, 0.55, 0.9],
                  colors: [
                    sky,
                    sky.withValues(alpha: 0.98),
                    sky.withValues(alpha: 0.35),
                    sky.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 200,
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (rect) => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFFFFFFFF),
                  Color(0xFFFFFFFF),
                  Color(0x00FFFFFF),
                ],
                stops: [0.0, 0.45, 1.0],
              ).createShader(rect),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    stops: [0.1, 0.5, 0.8],
                    colors: [
                      wash.withValues(alpha: 0.0),
                      wash.withValues(alpha: 0.35),
                      wash.withValues(alpha: 0.44),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
