import 'package:flutter/material.dart';
import '../../../../core/components/skeleton_box.dart';

/// Mirrors the pack shot and name in each Product Navigator row.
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
        child: Row(
          children: [
            SkeletonBox(
              width: 86,
              height: 78,
              borderRadius: BorderRadius.circular(12),
            ),
            const SizedBox(width: 16),
            const Expanded(child: _Bar(factor: 0.75, height: 16)),
          ],
        ),
      ),
    );
  }
}
