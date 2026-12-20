import 'package:flutter/material.dart';
import '../widgets/home_banner_carousel.dart';
import '../widgets/home_for_you_section.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/l10n/l10n.dart';
import '../../../../app/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../app/router/route_observer.dart';
import '../controllers/home_controller.dart';
import '../widgets/home_bento.dart';
import '../widgets/home_challenges_section.dart';
import '../widgets/home_header.dart';
import '../widgets/home_latest_products_section.dart';
import '../widgets/home_latest_updates.dart';
import '../widgets/home_product_spotlight.dart';
import '../widgets/home_search_bar.dart';
import '../widgets/home_skeleton_loader.dart';
import '../widgets/objection_quote_card.dart';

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
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with RouteAware, WidgetsBindingObserver {
  PageRoute<dynamic>? _subscribedRoute;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute<dynamic> && route != _subscribedRoute) {
      if (_subscribedRoute != null) appRouteObserver.unsubscribe(this);
      _subscribedRoute = route;
      appRouteObserver.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    if (_subscribedRoute != null) appRouteObserver.unsubscribe(this);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Back from a lesson, a material, search or any other pushed screen: read
  /// the dashboard again so Continue Learning shows what was just opened.
  @override
  void didPopNext() => _refreshFromServer();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshFromServer();
  }

  void _refreshFromServer() {
    if (!mounted) return;
    ref.read(homeControllerProvider.notifier).refreshQuietly();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final dashboardAsync = ref.watch(homeControllerProvider);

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
                  onRetry: () => ref.read(homeControllerProvider.notifier).refresh(),
                ),
              ),
            ),
            data: (dashboard) {
              final carouselBanners =
                  dashboard.banners.where((b) => b.isCarousel).toList();
              return RefreshIndicator(
                color: context.rxColors.primary,
                backgroundColor: context.rxColors.surface,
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
                      const SizedBox(height: RxSpacing.s16),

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
                                style: RxTypography.display(
                                  22,
                                  color: context.rxColors.textPrimary,
                                ),
                              ),
                              TextSpan(
                                text: 'start',
                                style: RxTypography.display(
                                  22,
                                  color: context.rxColors.textSecondary,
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
                        latestUpdates: dashboard.latestUpdates,
                        quizzes: dashboard.upcomingQuizzes,
                        upcomingChallenge: dashboard.upcomingChallenge,
                      ),
                      const SizedBox(height: RxSpacing.s20),
                      HomeLatestUpdatesSection(
                        updates: dashboard.latestUpdates,
                      ),
                      const SizedBox(height: RxSpacing.s20),
                      HomeChallengesSection(
                        upcomingChallenge: dashboard.upcomingChallenge,
                        quizzes: dashboard.upcomingQuizzes,
                      ),
                      const SizedBox(height: RxSpacing.s20),
                      HomeProductSpotlight(
                        recommendedProduct: dashboard.recommendedProduct,
                      ),
                      const SizedBox(height: RxSpacing.s20),
                      HomeLatestProductsSection(
                        products: dashboard.latestProducts,
                      ),
                      const SizedBox(height: RxSpacing.s20),
                      HomeForYouSection(
                        materials: dashboard.recentMaterials,
                        recommendedProduct: dashboard.recommendedProduct,
                      ),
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
