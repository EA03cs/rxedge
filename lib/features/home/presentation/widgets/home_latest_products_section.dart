import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/l10n/l10n.dart';
import '../../../../app/theme/theme.dart';
import '../../../learn/domain/entities/learning_entities.dart';
import '../../../learn/presentation/controllers/learn_controller.dart';
import '../../../learn/presentation/screens/learn_screen.dart';
import '../../../learn/presentation/screens/product_learning_screen.dart';
import '../../domain/entities/home_dashboard_entity.dart';
import 'home_for_you_card.dart';

/// "Latest products": the newest products this rep can see, newest first.
///
/// The list comes from the dashboard (`latestProducts`), ordered by the backend;
/// this widget never re-sorts it. Nothing renders when the list is empty, so a
/// backend that sends no products leaves no empty shelf behind.
class HomeLatestProductsSection extends ConsumerWidget {
  final List<RecommendedProductEntity> products;

  const HomeLatestProductsSection({super.key, this.products = const []});

  static const double _shelfHeight = 236;

  void _open(BuildContext context, WidgetRef ref, RecommendedProductEntity item) {
    final catalogue = ref.read(learnControllerProvider).valueOrNull ??
        const <ProductLearningEntity>[];
    ProductLearningEntity? product;
    for (final p in catalogue) {
      if (p.id == item.id || p.name == item.productName) {
        product = p;
        break;
      }
    }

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
    if (products.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.symmetric(horizontal: RxSpacing.s16),
          child: Text(
            context.l10n.homeLatestProducts,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: context.rxColors.textPrimary,
                  letterSpacing: -0.2,
                ),
          ),
        ),
        const SizedBox(height: RxSpacing.s12),
        SizedBox(
          height: _shelfHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding:
                const EdgeInsetsDirectional.symmetric(horizontal: RxSpacing.s16),
            itemCount: products.length,
            separatorBuilder: (context, index) => const SizedBox(width: 12),
            itemBuilder: (context, i) {
              final p = products[i];
              return HomeForYouCardView(
                card: HomeForYouCard(
                  title: p.productName,
                  productName: p.productName,
                  productImage: p.boxImageUrl,
                  badge: context.l10n.homeForYouNewBadge,
                  badgeColor: context.rxColors.primary,
                  stats: [(p.therapeuticArea, '')],
                  hasVideo: p.hasVideo,
                  onTap: () => _open(context, ref, p),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
