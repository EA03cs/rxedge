import 'package:flutter/material.dart';
import '../../../../app/theme/theme.dart';
import '../../../learn/domain/entities/learning_entities.dart';
import '../../../../core/widgets/product_visual.dart';
import 'home_bento.dart';
import 'home_clip_badge.dart';

/// The Home content card: a photo (or product pack shot), a badge, a title and
/// up to two stat columns.
///
/// Extracted from the "For you" carousel so the latest-products shelf renders
/// the same card instead of a second look-alike.
class HomeForYouCard {
  final String title;
  final String? imageUrl;
  final String? asset;
  final ProductLearningEntity? product;
  final String? productName;
  final String? productImage;
  final String badge;
  final Color badgeColor;
  final List<(String, String)> stats;
  final VoidCallback? onTap;

  /// The product has a short clip, so the card shows a play badge.
  final bool hasVideo;
  const HomeForYouCard({
    required this.title,
    this.imageUrl,
    this.asset,
    this.product,
    this.productName,
    this.productImage,
    required this.badge,
    required this.badgeColor,
    required this.stats,
    required this.onTap,
    this.hasVideo = false,
  });
}

/// `#RRGGBB` -> Color, or null when the value is not a plain hex colour.
Color? parseBrandColor(String? hex) {
  if (hex == null) return null;
  final m = RegExp(r'^#?([0-9a-fA-F]{6})$').firstMatch(hex.trim());
  if (m == null) return null;
  return Color(0xFF000000 | int.parse(m.group(1)!, radix: 16));
}

ProductKind parseProductKind(String? kind) {
  switch (kind?.trim().toLowerCase()) {
    case 'box':
      return ProductKind.box;
    case 'tube':
      return ProductKind.tube;
    case 'sachet':
      return ProductKind.sachet;
    default:
      return ProductKind.bottle;
  }
}

class HomeForYouCardView extends StatelessWidget {
  final HomeForYouCard card;
  const HomeForYouCardView({super.key, required this.card});

  Widget _photo(BuildContext context) {
    final p = card.product;
    if (p != null || card.productName != null) {
      final base = parseBrandColor(p?.brandColor) ?? context.rxColors.primary;
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(base, context.rxColors.surface, 0.8)!,
              Color.lerp(base, context.rxColors.surface, 0.55)!,
            ],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Center(
            child: ProductVisual(
              name: p?.name ?? card.productName!,
              imageUrl: p?.boxImageUrl ?? card.productImage,
              kind: parseProductKind(p?.kind),
              brandColor: base,
              height: 84,
            ),
          ),
        ),
      );
    }
    return HomePhoto(url: card.imageUrl, asset: card.asset);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 172,
      child: Material(
        color: context.rxColors.surface,
        borderRadius: BorderRadius.circular(RxRadii.card),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: card.onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 108,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        _photo(context),
                        if (card.hasVideo)
                          const PositionedDirectional(
                            bottom: 8,
                            end: 8,
                            child: ClipPlayBadge(),
                          ),
                        PositionedDirectional(
                          top: 8,
                          start: 8,
                          end: 8,
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: card.badgeColor,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  card.badge,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  card.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.rxColors.textPrimary,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
                const Spacer(),
                Row(
                  children: [
                    for (final s in card.stats.take(2))
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.$1,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: context.rxColors.textPrimary,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (s.$2.isNotEmpty)
                              Text(
                                s.$2,
                                maxLines: 1,
                                style: TextStyle(
                                  color: context.rxColors.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
