import 'package:flutter/material.dart';
import '../theme/theme.dart';
import 'skeleton_box.dart';

/// Full-screen loading placeholder that matches a typical list of cards:
/// a round thumbnail, two text lines and a short line per row.
class SkeletonList extends StatelessWidget {
  final int itemCount;
  final EdgeInsetsGeometry padding;
  const SkeletonList({
    super.key,
    this.itemCount = 6,
    this.padding = const EdgeInsetsDirectional.all(RxSpacing.s16),
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: padding,
        itemCount: itemCount,
        separatorBuilder: (_, _) => const SizedBox(height: RxSpacing.s12),
        itemBuilder: (_, _) => const Row(
          children: [
            SkeletonBox(width: 56, height: 56),
            SizedBox(width: RxSpacing.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox.text(width: double.infinity, height: 14),
                  SizedBox(height: RxSpacing.s8),
                  SkeletonBox.text(width: 140, height: 12),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
