import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/l10n/l10n.dart';
import '../../../../app/theme/theme.dart';
import '../../../challenges/presentation/screens/challenges_screen.dart';
import '../../domain/entities/home_dashboard_entity.dart';
import '../../../../core/widgets/rx_network_image.dart';
import 'continue_learning_card.dart';
import 'home_for_you_card.dart';
import 'learning_target.dart';

class HomeForYouSection extends ConsumerWidget {
  final HomeDashboardEntity dashboard;
  final bool resumeOnly;
  const HomeForYouSection({
    super.key,
    required this.dashboard,
    this.resumeOnly = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cards = <HomeForYouCard>[];
    if (dashboard.sectionVisible('continue_learning')) {
      final target = ref.watch(learningTargetProvider);
      final item = dashboard.resumeItem;
      final recommended = dashboard.recommendedProduct;
      if (target != null || item != null || recommended != null) {
        final fallback = ContinueLearningCard(
          item: item,
          recommendedProduct: recommended,
        );
        final resume =
            target != null || item?.source == ContinueLearningSource.lastOpened;
        cards.add(
          HomeForYouCard(
            title: target?.title ?? item?.itemTitle ?? recommended!.productName,
            imageUrl: target != null
                ? target.image
                : item?.imageUrl ?? recommended?.boxImageUrl,
            asset: 'assets/images/2-home_continue.jpg',
            badge: resume
                ? context.l10n.continueLearningTitle
                : context.l10n.homeNextUp,
            badgeColor: context.rxColors.primary,
            stats: [
              (
                target?.subtitle ??
                    item?.productName ??
                    recommended?.therapeuticArea ??
                    '',
                '',
              ),
            ],
            onTap: () => (target?.open ?? fallback.open)(context, ref),
          ),
        );
      }
    }

    final challenge = dashboard.challenge;
    if (!resumeOnly &&
        dashboard.sectionVisible('latest_challenges') &&
        challenge.title.trim().isNotEmpty) {
      cards.add(
        HomeForYouCard(
          title: challenge.title,
          imageUrl: challenge.imageUrl,
          asset: 'assets/images/4-home_challenge.jpg',
          badge: 'Latest Challenge',
          badgeColor: context.rxColors.primary,
          stats: [
            (
              challenge.daysLeft > 0
                  ? context.l10n.daysLeft(challenge.daysLeft)
                  : 'Active today',
              '',
            ),
          ],
          onTap: () => Navigator.of(context, rootNavigator: true).push<void>(
            MaterialPageRoute(
              builder: (_) => const ChallengesScreen(initialTabIndex: 0),
            ),
          ),
        ),
      );
    }
    if (cards.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: RxSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!resumeOnly) ...[
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: 'For ', style: RxTypography.display(22)),
                  TextSpan(
                    text: 'you',
                    style: RxTypography.display(
                      22,
                      color: context.rxColors.textSecondary,
                      weight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: RxSpacing.s12),
          ],
          for (final card in cards) ...[
            if (card != cards.first) const SizedBox(height: 10),
            _ForYouRow(card: card),
          ],
        ],
      ),
    );
  }
}

class _ForYouRow extends StatelessWidget {
  const _ForYouRow({required this.card});
  final HomeForYouCard card;

  @override
  Widget build(BuildContext context) {
    final colors = context.rxColors;
    final subtitle = card.stats.first.$1.trim();
    final hasImage = card.imageUrl?.trim().isNotEmpty == true;
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: colors.primary.withValues(alpha: .09)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: card.onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: ColoredBox(
                  color: colors.surfaceMuted,
                  child: SizedBox.square(
                    dimension: 84,
                    child: hasImage
                        ? RxNetworkImage(
                            imageUrl: card.imageUrl,
                            fit: BoxFit.contain,
                            fallbackAsset: card.asset,
                          )
                        : Image.asset(card.asset!, fit: BoxFit.cover),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      card.badge,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: card.badgeColor,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      card.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 17,
                        height: 1.2,
                        fontWeight: FontWeight.w800,
                        color: colors.textPrimary,
                      ),
                    ),
                    if (subtitle.isNotEmpty && subtitle != card.title) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.25,
                          fontWeight: FontWeight.w500,
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.chevron_right_rounded,
                color: colors.primary,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
