import 'package:flutter/material.dart';
import '../widgets/home_banner_carousel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/l10n/l10n.dart';
import '../../../../app/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../learn/presentation/controllers/learn_controller.dart';
import '../controllers/home_controller.dart';
import '../widgets/continue_learning_card.dart';
import '../widgets/home_challenges_section.dart';
import '../widgets/home_header.dart';
import '../widgets/home_latest_updates.dart';
import '../widgets/home_product_spotlight.dart';
import '../widgets/home_search_bar.dart';
import '../widgets/home_skeleton_loader.dart';
import '../widgets/objection_quote_card.dart';

/// Home Tab Screen
///
/// Goal: in 3 seconds the MR knows what to do today.
///
/// Order, top to bottom:
/// 1. Brand header, greeting and the floating search pill.
/// 2. Dashboard banner carousel (only banners with placement `carousel`).
/// 3. Continue learning: the last lesson or material opened, full width.
/// 4. Latest updates: new or re-issued materials and announcements.
/// 5. Latest challenges: the next challenge and the quizzes still open.
/// 6. Product spotlight: the product to focus on next.
/// 7. Objection of the month.
///
/// Library, Challenges and Feedback are reached from the bottom tabs, so Home
/// carries no duplicate shortcuts to them.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final dashboardAsync = ref.watch(homeControllerProvider);
    // Keeps the learn catalogue warm so a product banner or the continue card
    // opens the product/lesson itself instead of the catalogue list.
    ref.watch(learnControllerProvider);

    return RxBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: ColoredBox(
          color: Colors.transparent,
          child: SafeArea(
            top: false,
            bottom: false,
            child: dashboardAsync.when(
              loading: () => const HomeSkeletonLoader(),
              error: (error, _) => Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsetsDirectional.all(RxSpacing.s24),
                  child: ErrorState(
                    title: l10n.errorStateTitle,
                    description: l10n.errorStateDescription,
                    retryText: l10n.retry,
                    onRetry: () =>
                        ref.read(homeControllerProvider.notifier).refresh(),
                  ),
                ),
              ),
              data: (dashboard) {
                final carouselBanners =
                    dashboard.banners.where((b) => b.isCarousel).toList();
                return RefreshIndicator(
                  color: context.rxColors.primary,
                  backgroundColor: context.rxColors.surface,
                  onRefresh: () =>
                      ref.read(homeControllerProvider.notifier).refresh(),
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding:
                        const EdgeInsetsDirectional.only(bottom: RxSpacing.s24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            HomeHeader(
                              productName:
                                  dashboard.recommendedProduct?.productName,
                              productImageUrl:
                                  dashboard.recommendedProduct?.boxImageUrl,
                              bannerImageUrl: null,
                              stats: dashboard.stats,
                            ),
                            const PositionedDirectional(
                              start: 0,
                              end: 0,
                              bottom: -26,
                              child: HomeSearchBar(),
                            ),
                          ],
                        ),
                        const SizedBox(height: 50),
                        HomeBannerCarousel(banners: carouselBanners),
                        if (carouselBanners.isNotEmpty)
                          const SizedBox(height: RxSpacing.s16),
                        ContinueLearningCard(
                          item: dashboard.resumeItem,
                          recommendedProduct: dashboard.recommendedProduct,
                        ),
                        if (dashboard.latestUpdates.isNotEmpty) ...[
                          const SizedBox(height: RxSpacing.s20),
                          HomeLatestUpdatesSection(
                            updates: dashboard.latestUpdates,
                          ),
                        ],
                        if (dashboard.upcomingChallenge != null ||
                            dashboard.upcomingQuizzes.isNotEmpty) ...[
                          const SizedBox(height: RxSpacing.s20),
                          HomeChallengesSection(
                            upcomingChallenge: dashboard.upcomingChallenge,
                            quizzes: dashboard.upcomingQuizzes,
                          ),
                        ],
                        if ((dashboard.recommendedProduct?.productName ?? '')
                            .trim()
                            .isNotEmpty) ...[
                          const SizedBox(height: RxSpacing.s20),
                          HomeProductSpotlight(
                            recommendedProduct: dashboard.recommendedProduct,
                          ),
                        ],
                        const SizedBox(height: RxSpacing.s20),
                        ObjectionQuoteCard(objection: dashboard.objection),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
