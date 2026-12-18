import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../app/l10n/l10n.dart';
import '../../../../app/theme/theme.dart';
import '../../../../core/widgets/product_visual.dart';
import '../../../learn/domain/entities/learning_entities.dart';
import '../../../learn/presentation/controllers/learn_controller.dart';
import '../../../learn/presentation/screens/learn_screen.dart';
import '../../../learn/presentation/screens/product_learning_screen.dart';
import '../../domain/entities/home_dashboard_entity.dart';
import 'home_latest_updates.dart';

/// Home "Product spotlight": the product the rep should focus on next.
///
/// Uses the dashboard's recommended product; when that is missing the first
/// product from the learn catalogue is used so the block is never empty for a
/// rep who has products assigned.
class HomeProductSpotlight extends ConsumerWidget {
  final RecommendedProductEntity? recommendedProduct;

  const HomeProductSpotlight({super.key, this.recommendedProduct});

  void _open(BuildContext context, WidgetRef ref) {
    final products =
        ref.read(learnControllerProvider).valueOrNull ??
            const <ProductLearningEntity>[];
    ProductLearningEntity? product;
    for (final p in products) {
      if (p.id == recommendedProduct?.id ||
          p.name == recommendedProduct?.productName) {
        product = p;
        break;
      }
    }
    product ??= products.isEmpty ? null : products.first;

    Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(
        builder: (_) => product != null
            ? ProductLearningScreen(product: product)
            : const LearnScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.rxColors;
    final textTheme = Theme.of(context).textTheme;
    final l10n = context.l10n;

    final name = recommendedProduct?.productName ?? '';
    if (name.trim().isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: RxSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l10n.homeProductSpotlight,
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: RxSpacing.s10),
          AppCardSurface(
            child: InkWell(
              onTap: () => _open(context, ref),
              child: Padding(
                padding: const EdgeInsetsDirectional.all(RxSpacing.s12),
                child: Row(
                  children: [
                    SizedBox(
                      width: 66,
                      height: 66,
                      child: ProductVisual(
                        name: name,
                        imageUrl: recommendedProduct?.boxImageUrl,
                        height: 66,
                      ),
                    ),
                    const SizedBox(width: RxSpacing.s12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: colors.textPrimary,
                              fontSize: 14.5,
                            ),
                          ),
                          if ((recommendedProduct?.therapeuticArea ?? '')
                              .trim()
                              .isNotEmpty) ...[
                            const SizedBox(height: RxSpacing.s2),
                            Text(
                              recommendedProduct!.therapeuticArea,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySmall?.copyWith(
                                color: colors.textSecondary,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: RxSpacing.s8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l10n.homeExploreProduct,
                          style: textTheme.labelSmall?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          LucideIcons.arrowRight,
                          size: 14,
                          color: colors.primary,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
