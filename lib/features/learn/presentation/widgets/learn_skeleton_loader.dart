import 'package:flutter/material.dart';
import '../../../../core/components/skeleton_box.dart';

/// Loading skeleton for the Product Navigator (v2 frame 36-4): title and
/// subtitle, search pill, three product cards (tile, text lines, three quick
/// links) and the guide card. Widths are fractions of the screen so it never
/// overflows on narrow devices.
class LearnSkeletonLoader extends StatelessWidget {
  const LearnSkeletonLoader({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.fromSTEB(20.0, 14.0, 20.0, 20.0),
      physics: const NeverScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _Bar(factor: 0.55, height: 24.0),
          const SizedBox(height: 6.0),
          const _Bar(factor: 0.7, height: 11.0),
          const SizedBox(height: 12.0),
          SkeletonBox(
            height: 40.0,
            borderRadius: BorderRadius.circular(999.0),
          ),
          const SizedBox(height: 14.0),
          ...List.generate(3, (_) => const _ProductCardSkeleton()),
          SkeletonBox(height: 56.0, borderRadius: BorderRadius.circular(18.0)),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  final double factor;
  final double height;

  const _Bar({required this.factor, required this.height});

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      widthFactor: factor,
      alignment: AlignmentDirectional.centerStart,
      child: SkeletonBox(height: height),
    );
  }
}

class _ProductCardSkeleton extends StatelessWidget {
  const _ProductCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 12.0),
      child: Container(
        padding: const EdgeInsetsDirectional.fromSTEB(12.0, 12.0, 12.0, 10.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18.0),
        ),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(
                  width: 52.0,
                  height: 62.0,
                  borderRadius: BorderRadius.circular(12.0),
                ),
                const SizedBox(width: 12.0),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Bar(factor: 0.6, height: 15.0),
                      SizedBox(height: 6.0),
                      _Bar(factor: 0.4, height: 10.0),
                      SizedBox(height: 8.0),
                      _Bar(factor: 1.0, height: 11.0),
                      SizedBox(height: 5.0),
                      _Bar(factor: 0.8, height: 11.0),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10.0),
            Row(
              children: [
                for (var i = 0; i < 3; i++) ...[
                  if (i > 0) const SizedBox(width: 8.0),
                  Expanded(
                    child: SkeletonBox(
                      height: 32.0,
                      borderRadius: BorderRadius.circular(999.0),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
