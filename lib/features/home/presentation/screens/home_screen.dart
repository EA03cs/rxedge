import 'package:flutter/material.dart';
import '../widgets/home_banner_carousel.dart';
import '../widgets/home_for_you_section.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/l10n/l10n.dart';
import '../../../../app/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../app/router/route_observer.dart';
import '../controllers/home_controller.dart';
import '../open_tracking.dart';
import '../../domain/entities/home_dashboard_entity.dart';
import '../widgets/home_bento.dart';
import '../widgets/home_challenges_section.dart';
import '../widgets/home_header.dart';
import '../widgets/learning_target.dart';
import '../widgets/home_latest_updates.dart';
import '../widgets/home_product_spotlight.dart';
import '../widgets/home_spotlight_banner.dart';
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(learningLocationProvider.notifier).sync();
    });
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
    ref.read(learningLocationProvider.notifier).sync();
    ref.read(homeControllerProvider.notifier).refreshQuietly();
  }

  /// The order Home renders in when the dashboard has not set one: the same
  /// default the backend serves. The banner hero comes first, directly under
  /// the search bar, then Quick start.
  static const List<String> _defaultSectionOrder = [
    'banners',
    'continue_learning',
    'latest_updates',
    'latest_challenges',
    'product_spotlight',
    'for_you',
    'objection_of_month',
  ];

  /// Every section the dashboard can order, keyed by the same keys the backend
  /// uses. A section with nothing to show returns null and leaves no gap.
  Widget? _sectionWidget(
    BuildContext context,
    WidgetRef ref,
    HomeDashboardEntity dashboard,
    String key,
  ) {
    switch (key) {
      case 'banners':
        final carousel = dashboard.banners
            .where((HomeBannerEntity b) => b.isCarousel)
            .toList();
        if (carousel.isEmpty) return null;
        return HomeBannerCarousel(banners: carousel);
      case 'latest_updates':
        if (dashboard.latestUpdates.isEmpty) return null;
        return HomeLatestUpdatesSection(updates: dashboard.latestUpdates);
      case 'latest_challenges':
        if (dashboard.upcomingChallenge == null &&
            dashboard.upcomingQuizzes.isEmpty &&
            dashboard.challenge.title.trim().isEmpty) {
          return null;
        }
        return HomeChallengesSection(
          upcomingChallenge: dashboard.upcomingChallenge,
          quizzes: dashboard.upcomingQuizzes,
        );
      case 'product_spotlight':
        if (dashboard.spotlightBanners.isNotEmpty) {
          return HomeSpotlightBanner(banners: dashboard.spotlightBanners);
        }
        if (dashboard.recommendedProduct == null) return null;
        return HomeProductSpotlight(
          recommendedProduct: dashboard.recommendedProduct,
        );
      case 'for_you':
        return HomeForYouSection(dashboard: dashboard);
      case 'objection_of_month':
        if (dashboard.objection.doctorQuote.trim().isEmpty) return null;
        return ObjectionQuoteCard(objection: dashboard.objection);
      default:
        return null;
    }
  }

  /// The Quick start block: the Continue learning tile plus the two shortcuts
  /// that change from day to day. Its own key is `continue_learning`, so it
  /// moves with the order the dashboard set.
  Widget _quickStart(
    BuildContext context,
    HomeDashboardEntity dashboard, {
    required bool showContinue,
    required bool showUpdatesTile,
    required bool showChallengesTile,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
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
          target: showContinue ? ref.watch(learningTargetProvider) : null,
          lesson: dashboard.resumeItem,
          recommendedProduct: dashboard.recommendedProduct,
          challenge: dashboard.challenge,
          latestUpdates: dashboard.latestUpdates,
          quizzes: dashboard.upcomingQuizzes,
          upcomingChallenge: dashboard.upcomingChallenge,
          showContinue: showContinue,
          showLatestUpdates: showUpdatesTile,
          showLatestChallenges: showChallengesTile,
        ),
      ],
    );
  }

  /// The whole Home body in the dashboard's order: the header, then every
  /// section the dashboard left visible, in its order. Quick start is the
  /// `continue_learning` entry, so a banner ordered before it sits under the
  /// search bar.
  List<Widget> _sections(
    BuildContext context,
    WidgetRef ref,
    HomeDashboardEntity dashboard,
  ) {
    final showContinue = dashboard.sectionVisible('continue_learning');
    final showUpdatesTile = dashboard.sectionVisible('latest_updates');
    final showChallengesTile = dashboard.sectionVisible('latest_challenges');
    final showBento = showContinue || showUpdatesTile || showChallengesTile;

    final ordered = dashboard.orderedSections(_defaultSectionOrder);
    final widgets = <Widget>[];

    void add(Widget widget) {
      if (widgets.isNotEmpty) widgets.add(const SizedBox(height: RxSpacing.s20));
      widgets.add(widget);
    }

    for (final key in ordered) {
      if (!dashboard.sectionVisible(key)) continue;
      if (key == 'continue_learning') {
        if (!showBento) continue;
        add(_quickStart(
          context,
          dashboard,
          showContinue: showContinue,
          showUpdatesTile: showUpdatesTile,
          showChallengesTile: showChallengesTile,
        ));
        continue;
      }
      final widget = _sectionWidget(context, ref, dashboard, key);
      if (widget != null) add(widget);
    }

    return [const SizedBox(height: 50), ...widgets];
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
              return RefreshIndicator(
                color: context.rxColors.primary,
                backgroundColor: context.rxColors.surface,
                onRefresh: () async {
                  await Future.wait([
                    ref.read(learningLocationProvider.notifier).sync(),
                    ref.read(homeControllerProvider.notifier).refresh(),
                  ]);
                },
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
                      ..._sections(context, ref, dashboard),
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
