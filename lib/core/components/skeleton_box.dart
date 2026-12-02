import 'package:flutter/material.dart';
import '../theme/theme.dart';

/// RxEdge Skeleton Box
///
/// Follows UX Law:
/// "Every screen has designed loading (skeleton)."
/// A soft light band sweeps across the placeholder (shimmer).
class SkeletonBox extends StatefulWidget {
  final double? width;
  final double height;
  final BorderRadius? borderRadius;
  final bool isCircle;

  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius,
    this.isCircle = false,
  });

  /// Skeleton for standard text line
  const SkeletonBox.text({
    super.key,
    this.width,
    this.height = 14.0,
    this.borderRadius,
  }) : isCircle = false;

  /// Skeleton for circle avatar or icon container
  const SkeletonBox.circle({
    super.key,
    required double size,
  })  : width = size,
        height = size,
        borderRadius = null,
        isCircle = true;

  /// Skeleton for standard 12dp card
  const SkeletonBox.card({
    super.key,
    this.width = double.infinity,
    this.height = 120.0,
    this.borderRadius = RxRadii.borderCard,
  }) : isCircle = false;

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.rxColors;
    final base = colors.surfaceMuted;
    final highlight = Color.lerp(base, colors.surface, 0.75) ?? base;

    return AnimatedBuilder(
      animation: _animController,
      builder: (context, child) {
        final t = _animController.value;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(-1.5 + 3.0 * t, -0.3),
              end: Alignment(-0.5 + 3.0 * t, 0.3),
              colors: [base, highlight, base],
              stops: const [0.25, 0.5, 0.75],
            ),
            shape: widget.isCircle ? BoxShape.circle : BoxShape.rectangle,
            borderRadius: widget.isCircle
                ? null
                : (widget.borderRadius ??
                    BorderRadius.circular(
                        widget.height > 20 ? RxRadii.card : 4.0)),
            border: Border.all(
              color: colors.border.withValues(alpha: 0.6),
              width: RxShadows.hairlineBorderWidth,
            ),
          ),
        );
      },
    );
  }
}
