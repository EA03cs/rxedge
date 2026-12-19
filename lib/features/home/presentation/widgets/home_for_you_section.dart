import '../../../../app/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/theme.dart';
import '../../../../core/widgets/product_visual.dart';
import '../../../challenges/domain/entities/challenges_entities.dart';
import '../../../challenges/presentation/controllers/challenges_controller.dart';
import '../../../challenges/presentation/screens/challenges_screen.dart';
import '../../../learn/domain/entities/learning_entities.dart';
import '../../../learn/presentation/controllers/learn_controller.dart';
import '../../../learn/presentation/screens/product_learning_screen.dart';
import '../../../library/presentation/screens/library_screen.dart';
import '../../domain/entities/home_dashboard_entity.dart';
import 'home_bento.dart';
import '../open_tracking.dart';
import 'home_material_opener.dart';

/// "For you": one horizontal carousel of photo cards.
///
/// Card types: Quick quiz (challengesController), Library material
/// (dashboard.recentMaterials) and Product (learnController).
/// Photos come from backend data (`imageUrl` / `thumbnailUrl` / `boxImageUrl`);
/// each type falls back to a bundled themed photo.
class HomeForYouSection extends ConsumerWidget {
  final List<MaterialUpdateEntity> materials;
  final RecommendedProductEntity? recommendedProduct;
  const HomeForYouSection({
    super.key,
    required this.materials,
    this.recommendedProduct,
  });

  static const _quizAsset = 'assets/images/15-home_tool_quiz.jpg';
  static const _materialAssets = [
    'assets/images/11-home_new_a.jpg',
    'assets/images/12-home_new_b.jpg',
    'assets/images/13-home_new_c.jpg',
  ];

  static Color? parseColor(String? hex) {
    if (hex == null) return null;
    final m = RegExp(r'^#?([0-9a-fA-F]{6})$').firstMatch(hex.trim());
    if (m == null) return null;
    return Color(0xFF000000 | int.parse(m.group(1)!, radix: 16));
  }

  static ProductKind parseKind(String? kind) {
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

  void _push(BuildContext c, Widget w) => Navigator.of(c, rootNavigator: true)
      .push<void>(MaterialPageRoute(builder: (_) => w));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quizzes = ref.watch(challengesControllerProvider).valueOrNull?.quizzes ??
        const <QuickQuizEntity>[];
    final products =
        ref.watch(learnControllerProvider).valueOrNull ?? const <ProductLearningEntity>[];

    final cards = <_ForYouCard>[];
    for (final q in quizzes.where((q) => q.isOpen && !q.isCompleted).take(2)) {
      cards.add(_ForYouCard(
        title: q.title,
        imageUrl: q.imageUrl,
        asset: _quizAsset,
        badge: q.endDate != null ? context.l10n.daysLeft(q.daysUntilClose) : context.l10n.homeForYouQuizBadge,
        badgeColor: context.rxColors.accent,
        stats: [
          ('${q.displayQuestionCount}', context.l10n.homeStatQuestions),
          if (q.passingScore != null)
            ('${q.passingScore}%', context.l10n.homeStatToPass)
          else
            ('${q.durationMinutes}', context.l10n.homeStatMin),
        ],
        onTap: () => _push(context, const ChallengesScreen(initialTabIndex: 1)),
      ));
    }
    for (var i = 0; i < materials.take(3).length; i++) {
      final m = materials[i];
      final isNew = m.badgeType == MaterialBadgeType.newRelease;
      final url = (m.fileUrl ?? '').toLowerCase();
      cards.add(_ForYouCard(
        title: m.title,
        imageUrl: m.thumbnailUrl,
        asset: _materialAssets[i % _materialAssets.length],
        badge: isNew ? context.l10n.homeForYouNewBadge : context.l10n.homeForYouUpdatedBadge,
        badgeColor: context.rxColors.primary,
        stats: [
          (url.endsWith('.pdf') ? context.l10n.homeFileTypePdf : context.l10n.homeFileTypeAid, context.l10n.homeStatType),
          ('${m.updatedAt.day}/${m.updatedAt.month}', context.l10n.homeStatUpdated),
        ],
        onTap: () {
          trackMaterialOpened(ref, m.id);
          openHomeMaterial(
            context,
            id: m.id,
            title: m.title,
            fileUrl: m.fileUrl,
            thumbnailUrl: m.thumbnailUrl,
            updatedAt: m.updatedAt,
          );
        },
      ));
    }
    for (final p in products.take(4)) {
      cards.add(_ForYouCard(
        title: p.name,
        product: p,
        badge: context.l10n.labelProduct,
        badgeColor: parseColor(p.brandColor) ?? context.rxColors.primary,
        stats: [(p.therapeuticArea, '')],
        onTap: () => _push(context, ProductLearningScreen(product: p)),
      ));
    }
    if (products.isEmpty && recommendedProduct != null) {
      cards.add(_ForYouCard(
        title: recommendedProduct!.productName,
        productName: recommendedProduct!.productName,
        productImage: recommendedProduct!.boxImageUrl,
        badge: context.l10n.labelProduct,
        badgeColor: context.rxColors.primary,
        stats: [(recommendedProduct!.therapeuticArea, '')],
        onTap: null,
      ));
    }
    if (cards.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.symmetric(horizontal: RxSpacing.s16),
          child: Row(
            children: [
              Expanded(
                child: Text.rich(TextSpan(children: [
                  TextSpan(text: 'For ', style: RxTypography.display(22)),
                  TextSpan(
                    text: 'you',
                    style: RxTypography.display(22,
                        color: context.rxColors.textSecondary, weight: FontWeight.w400),
                  ),
                ])),
              ),
              Material(
                color: context.rxColors.surface,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => _push(context, const LibraryScreen()),
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Icon(Icons.arrow_forward, size: 18, color: context.rxColors.textPrimary),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: RxSpacing.s12),
        SizedBox(
          height: 236,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsetsDirectional.symmetric(horizontal: RxSpacing.s16),
            itemCount: cards.length,
            separatorBuilder: (context, index) => const SizedBox(width: 12),
            itemBuilder: (context, i) => _CardView(card: cards[i]),
          ),
        ),
      ],
    );
  }
}

class _ForYouCard {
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
  const _ForYouCard({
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
  });
}

class _CardView extends StatelessWidget {
  final _ForYouCard card;
  const _CardView({required this.card});

  Widget _photo(BuildContext context) {
    final p = card.product;
    if (p != null || card.productName != null) {
      final base = HomeForYouSection.parseColor(p?.brandColor) ?? context.rxColors.primary;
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
              kind: HomeForYouSection.parseKind(p?.kind),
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
                        PositionedDirectional(
                          top: 8,
                          start: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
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
