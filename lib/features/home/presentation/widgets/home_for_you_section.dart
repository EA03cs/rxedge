import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/l10n/l10n.dart';
import '../../../../app/theme/theme.dart';
import '../../../challenges/presentation/screens/challenges_screen.dart';
import '../../domain/entities/home_dashboard_entity.dart';
import 'continue_learning_card.dart';
import 'home_for_you_card.dart';
import 'learning_target.dart';

class HomeForYouSection extends ConsumerWidget {
  final HomeDashboardEntity dashboard;
  const HomeForYouSection({super.key, required this.dashboard});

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
    if (dashboard.sectionVisible('latest_challenges') &&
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
          SizedBox(
            height: 236,
            child: Row(
              children: [
                for (final card in cards) ...[
                  if (card != cards.first) const SizedBox(width: 12),
                  Expanded(child: HomeForYouCardView(card: card)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
