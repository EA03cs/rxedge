import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/l10n/l10n.dart';
import '../../../../app/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../controllers/home_controller.dart';
import '../widgets/home_bento.dart';
import '../widgets/home_header.dart';
import '../widgets/home_search_bar.dart';
import '../widgets/home_skeleton_loader.dart';
import '../widgets/objection_quote_card.dart';
import '../widgets/whats_new_section.dart';

/// Home Tab Screen
///
/// Goal: In 3 seconds the MR knows what to do today.
///
/// Executive Visual Hierarchy:
/// 1. Top Brand Header: Mentholatum logo, language pill, notification bell, user avatar.
/// 2. Personalized Greeting Row: Salutation, Rep First Name, Subtitle, 3D graduation cap illustration.
/// 3. Modern Pill Search Bar with circular teal filter action.
/// 4. Sapphire "Continue Learning" card with mint progress and glowing 3D heart hologram.
/// 5. Slim Stats Strip: 3 modern cards with pastel badges and bottom wave charts.
/// 6. Unified Quick Actions card: 4 pastel shortcuts (Visual Aid, Quick Quiz, Challenge, Log Voice).
/// 7. 3D Monthly Challenge card: Left dark teal block with 3D trophy, days left pill, progress, rank.
/// 8. Doctor Objection of the Month & What's New.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final dashboardAsync = ref.watch(homeControllerProvider);

    return Scaffold(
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
                  onRetry: () => ref.read(homeControllerProvider.notifier).refresh(),
                ),
              ),
            ),
            data: (dashboard) {
              return RefreshIndicator(
                color: context.rxColors.primary,
                backgroundColor: Colors.white,
                onRefresh: () => ref.read(homeControllerProvider.notifier).refresh(),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsetsDirectional.only(bottom: RxSpacing.s24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. Corporate Brand Header & Rep Greeting
                      // Hero header with the search pill floating on its edge
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          HomeHeader(
                            productName: dashboard.recommendedProduct?.productName,
                            productImageUrl: dashboard.recommendedProduct?.boxImageUrl,
                            bannerImageUrl: dashboard.banners.isNotEmpty
                                ? dashboard.banners.first.imageUrl
                                : null,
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
                      const SizedBox(height: RxSpacing.s40),

                      // 2. Quick start bento
                      Padding(
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: RxSpacing.s16,
                        ),
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: 'Quick ',
                                style: RxTypography.display(22),
                              ),
                              TextSpan(
                                text: 'start',
                                style: RxTypography.display(
                                  22,
                                  color: const Color(0xFF5B7388),
                                  weight: FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: RxSpacing.s12),
                      HomeBento(
                        lesson: dashboard.continueLesson,
                        recommendedProduct: dashboard.recommendedProduct,
                        challenge: dashboard.challenge,
                        continueImageUrl: dashboard.banners.length > 1
                            ? dashboard.banners[1].imageUrl
                            : null,
                        libraryImageUrl: dashboard.banners.length > 2
                            ? dashboard.banners[2].imageUrl
                            : null,
                        challengeImageUrl: dashboard.banners.length > 3
                            ? dashboard.banners[3].imageUrl
                            : null,
                      ),
                      const SizedBox(height: RxSpacing.s16),

                      // 6. Objection of the Month
                      ObjectionQuoteCard(objection: dashboard.objection),
                      const SizedBox(height: RxSpacing.s16),

                      // 7. What's New (compact 2-3 items)
                      WhatsNewSection(materials: dashboard.recentMaterials),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
