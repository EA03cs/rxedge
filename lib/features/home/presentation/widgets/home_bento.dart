import 'learning_target.dart';
import '../open_tracking.dart';
import '../../../../app/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../app/theme/theme.dart';
import '../../../../core/widgets/rx_network_image.dart';
import '../../../challenges/presentation/screens/challenges_screen.dart';
import '../../domain/entities/home_dashboard_entity.dart';
import 'continue_learning_card.dart';
import 'home_material_opener.dart';
import 'home_targets.dart';

/// Photo slot. A dashboard URL (HomeBanner) wins when present. With no image,
/// the bundled photo from assets/images/ is shown in debug and release alike;
/// a slot with no bundled photo shows a neutral brand gradient.
class HomePhoto extends StatelessWidget {
  final String? url;
  final String? asset;
  const HomePhoto({super.key, required this.url, this.asset});

  @override
  Widget build(BuildContext context) {
    final placeholder = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            context.rxColors.primary,
            const Color(0xFF00305A),
          ],
        ),
      ),
    );
    final showBundled = asset != null;
    if (url == null || url!.trim().isEmpty) {
      if (!showBundled) return placeholder;
      return Image.asset(
        asset!,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stack) => placeholder,
      );
    }
    return RxNetworkImage(
      imageUrl: url,
      fallbackAsset: showBundled ? asset : null,
      fit: BoxFit.cover,
      fallbackColor: Colors.white,
      fallbackBackground: Colors.transparent,
    );
  }
}

/// "Quick start" bento: Continue learning (large) plus the two dynamic
/// shortcuts that change from day to day — latest updates and latest
/// challenges.
///
/// Library and Challenges used to have tiles here. They are permanent tabs in
/// the bottom navigation, so the tiles repeated the navigation and took the
/// space these shortcuts now use. Each shortcut reads the same dashboard data
/// as the section further down and opens the same destination that section's
/// first row opens.
class HomeBento extends ConsumerWidget {
  final LearningTarget? target;
  final ContinueLearningEntity? lesson;
  final RecommendedProductEntity? recommendedProduct;
  final MonthlyChallengeEntity challenge;
  final List<HomeUpdateEntity> latestUpdates;
  final List<UpcomingQuizEntity> quizzes;
  final UpcomingChallengeEntity? upcomingChallenge;
  final String? continueImageUrl;

  /// Set by the Home layout the admin saved: a switched-off section hides its
  /// tile here too, so the switch means the same thing everywhere on Home.
  final bool showContinue;
  final bool showLatestUpdates;
  final bool showLatestChallenges;

  const HomeBento({
    super.key,
    this.target,
    required this.lesson,
    required this.recommendedProduct,
    required this.challenge,
    this.latestUpdates = const [],
    this.quizzes = const [],
    this.upcomingChallenge,
    this.continueImageUrl,
    this.showContinue = true,
    this.showLatestUpdates = true,
    this.showLatestChallenges = true,
  });

  Widget _tile({
    required VoidCallback onTap,
    required Widget child,
    Gradient? gradient,
    Color? color,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(RxRadii.hero),
        child: Ink(
          decoration: BoxDecoration(
            color: color,
            gradient: gradient,
            borderRadius: BorderRadius.circular(RxRadii.hero),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(RxRadii.hero),
            child: SizedBox.expand(child: child),
          ),
        ),
      ),
    );
  }

  /// Compact shortcut tile: one icon, a quiet label, today's value and an
  /// optional count, with the same arrow affordance as the Continue tile so it
  /// reads as a way in rather than a leftover grid cell.
  Widget _shortcutTile(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    String? meta,
    required VoidCallback onTap,
  }) {
    return _tile(
      onTap: onTap,
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF0B2A4A), Color(0xFF123E6B)],
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 12, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: const BoxDecoration(
                    color: Color(0xFF2FB8C9),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 15, color: Colors.white),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.1,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      value,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        height: 1.22,
                      ),
                    ),
                    if (meta != null && meta.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        meta,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.62),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          PositionedDirectional(
            top: 11,
            end: 11,
            child: Icon(
              LucideIcons.arrowUpRight,
              size: 14,
              color: Colors.white.withValues(alpha: 0.55),
            ),
          ),
        ],
      ),
    );
  }

  /// Same destination as the first row of "Latest updates": the newest item
  /// opens in its viewer, an announcement follows its banner target.
  void _openLatestUpdate(
    BuildContext context,
    WidgetRef ref,
    HomeUpdateEntity update,
  ) {
    if (update.isMaterial) {
      trackMaterialOpened(ref, update.id);
      openHomeMaterial(
        context,
        id: update.id,
        title: update.title,
        fileUrl: update.fileUrl,
        thumbnailUrl: update.imageUrl,
        productName: update.productName,
        mimeType: update.mimeType,
        updatedAt: update.occurredAt,
      );
      return;
    }
    openHomeTarget(
      context,
      ref,
      targetType: update.targetType,
      targetId: update.targetId,
      targetRoute: update.targetRoute,
    );
  }

  void _openChallenges(BuildContext context, {required int tab}) {
    Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(
        builder: (_) => ChallengesScreen(initialTabIndex: tab),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final hasContinue = target != null || lesson != null;
    final title = target?.title ?? (lesson != null
        ? lesson!.productName
        : (recommendedProduct != null
            ? 'Start with ${recommendedProduct!.productName}'
            : 'Start learning'));
    final subtitle = target?.subtitle ?? (lesson != null
        ? lesson!.lessonTitle
        : (recommendedProduct?.therapeuticArea ?? 'Pick a product'));
    final cardLesson = ContinueLearningCard(
      item: lesson,
      recommendedProduct: recommendedProduct,
    );

    final continueTile = _tile(
      onTap: () => (target?.open ?? cardLesson.open)(context, ref),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [const Color(0xFF2F8FD6), context.rxColors.primary, const Color(0xFF00467F)],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: HomePhoto(url: continueImageUrl, asset: 'assets/images/2-home_continue.jpg'),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    context.rxColors.primary.withValues(alpha: 0.05),
                    const Color(0xFF00305A).withValues(alpha: 0.6),
                  ],
                ),
              ),
            ),
          ),
          PositionedDirectional(
            start: 14,
            end: 14,
            bottom: 14,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: RxTypography.display(20, color: Colors.white),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12,
                  ),
                ),
                if (target == null && lesson != null) ...[
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: RxRadii.borderPill,
                    child: LinearProgressIndicator(
                      value: lesson!.progress.clamp(0.0, 1.0),
                      minHeight: 4,
                      backgroundColor: Colors.white.withValues(alpha: 0.25),
                      valueColor: const AlwaysStoppedAnimation(Colors.white),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsetsDirectional.symmetric(horizontal: 12, vertical: 6),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: RxRadii.borderPill,
                  ),
                  child: Text(
                    hasContinue ? context.l10n.homeContinueLabel : context.l10n.homeStartLessonLabel,
                    style: TextStyle(
                      color: context.rxColors.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    // Latest challenges shows the live challenge when there is one, then the
    // next scheduled challenge, then the first quiz the rep can take.
    final challengeTitle = challenge.title.trim().isNotEmpty
        ? challenge.title
        : (upcomingChallenge?.title.trim().isNotEmpty ?? false
            ? upcomingChallenge!.title
            : (quizzes.isNotEmpty ? quizzes.first.title : ''));
    final challengeTab = challenge.title.trim().isNotEmpty ||
            (upcomingChallenge?.title.trim().isNotEmpty ?? false)
        ? 0
        : 1;

    final shortcuts = <Widget>[
      if (showLatestUpdates && latestUpdates.isNotEmpty)
        _shortcutTile(
          context,
          icon: LucideIcons.newspaper,
          label: context.l10n.homeLatestUpdates,
          value: latestUpdates.first.title,
          meta: latestUpdates.length > 1
              ? '+${latestUpdates.length - 1} more'
              : null,
          onTap: () => _openLatestUpdate(context, ref, latestUpdates.first),
        ),
      if (showLatestChallenges && challengeTitle.isNotEmpty)
        _shortcutTile(
          context,
          icon: LucideIcons.trophy,
          label: context.l10n.homeLatestChallenges,
          value: challengeTitle,
          meta: challenge.title.trim().isNotEmpty && challenge.daysLeft > 0
              ? '${challenge.daysLeft} days left'
              : null,
          onTap: () => _openChallenges(context, tab: challengeTab),
        ),
    ];

    // Nothing visible at all: leave no empty block behind.
    if (!showContinue && shortcuts.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: RxSpacing.s16),
      child: SizedBox(
        height: 258,
        child: Row(
          children: [
            if (showContinue) Expanded(child: continueTile),
            if (shortcuts.isNotEmpty) ...[
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  children: [
                    for (var i = 0; i < shortcuts.length; i++) ...[
                      if (i > 0) const SizedBox(height: 12),
                      Expanded(child: shortcuts[i]),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
