import '../../../../app/l10n/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../app/theme/theme.dart';
import '../../../../core/widgets/rx_network_image.dart';
import '../../../challenges/presentation/screens/challenges_screen.dart';
import '../../../library/presentation/screens/library_screen.dart';
import '../../domain/entities/home_dashboard_entity.dart';
import 'continue_learning_card.dart';

/// Demo switch for the bundled placeholder photos. True in debug builds
/// (kDebugMode): photo slots with no dashboard image show their bundled photo
/// and the banner carousel shows its bundled default banner, so client demos
/// never look empty. Release builds stay server-only: a dashboard image or the
/// neutral gradient, never a bundled photo. Tests can set it to false to
/// render release behavior.
bool rxHomeDebugPlaceholders = kDebugMode;

/// Photo slot. A dashboard URL (HomeBanner) wins when present. With no image:
/// debug builds show the bundled placeholder photo (see
/// [rxHomeDebugPlaceholders]), release builds show a neutral brand gradient.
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
    final showBundled = rxHomeDebugPlaceholders && asset != null;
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

/// "Quick start" bento: Continue learning (large), Library, Challenge.
///
/// Photos come from dashboard data (HomeBanner order: 1 = Continue learning,
/// 2 = Library). With no image, debug builds show bundled placeholder photos
/// and release builds fall back to a brand gradient.
class HomeBento extends ConsumerWidget {
  final ContinueLearningEntity? lesson;
  final RecommendedProductEntity? recommendedProduct;
  final MonthlyChallengeEntity challenge;
  final String? continueImageUrl;
  final String? libraryImageUrl;
  final String? challengeImageUrl;

  const HomeBento({
    super.key,
    required this.lesson,
    required this.recommendedProduct,
    required this.challenge,
    this.continueImageUrl,
    this.libraryImageUrl,
    this.challengeImageUrl,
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final hasContinue = lesson != null;
    final title = hasContinue
        ? lesson!.productName
        : (recommendedProduct != null
            ? 'Start with ${recommendedProduct!.productName}'
            : 'Start learning');
    final subtitle = hasContinue
        ? lesson!.lessonTitle
        : (recommendedProduct?.therapeuticArea ?? 'Pick a product');
    final cardLesson = ContinueLearningCard(
      lesson: lesson,
      recommendedProduct: recommendedProduct,
    );
    final showChallenge = challenge.id.isNotEmpty || challenge.title.isNotEmpty;

    final continueTile = _tile(
      onTap: () => cardLesson.openLearning(context, ref),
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
                if (hasContinue) ...[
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
          PositionedDirectional(
            top: 12,
            end: 12,
            child: Container(
              width: 30,
              height: 30,
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: Icon(LucideIcons.arrowUpRight, size: 16, color: context.rxColors.primary),
            ),
          ),
        ],
      ),
    );

    final libraryTile = _tile(
      onTap: () => Navigator.of(context, rootNavigator: true).push<void>(
        MaterialPageRoute(builder: (_) => const LibraryScreen()),
      ),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFBFE0F7), Color(0xFF6DB3E3)],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: HomePhoto(url: libraryImageUrl, asset: 'assets/images/3-home_library.jpg'),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    context.rxColors.primary.withValues(alpha: 0.05),
                    const Color(0xFF00305A).withValues(alpha: 0.55),
                  ],
                ),
              ),
            ),
          ),
          PositionedDirectional(
            start: 14,
            bottom: 12,
            end: 12,
            child: Text(
              context.l10n.homeLibraryTitle,
              style: RxTypography.display(
                18,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );

    final challengeTile = _tile(
      onTap: () => Navigator.of(context, rootNavigator: true).push<void>(
        MaterialPageRoute(builder: (_) => const ChallengesScreen(initialTabIndex: 0)),
      ),
      color: const Color(0xFF0B2A4A),
      child: Stack(
        children: [
          Positioned.fill(
            child: HomePhoto(url: challengeImageUrl, asset: 'assets/images/4-home_challenge.jpg'),
          ),
          Positioned.fill(
            child: ColoredBox(color: const Color(0xFF0B2A4A).withValues(alpha: 0.82)),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.all(12),
            child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              width: 26,
              height: 26,
              decoration: const BoxDecoration(color: Color(0xFF2FB8C9), shape: BoxShape.circle),
              child: const Icon(LucideIcons.trophy, size: 16, color: Colors.white),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  showChallenge ? challenge.title : context.l10n.homeChallengesTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
                if (showChallenge) ...[
                  const SizedBox(height: 2),
                  Text(
                    '${challenge.daysLeft} days left',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 11),
                  ),
                ],
              ],
            ),
          ],
        ),
          ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: RxSpacing.s16),
      child: SizedBox(
        height: 258,
        child: Row(
          children: [
            Expanded(child: continueTile),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                children: [
                  Expanded(child: libraryTile),
                  const SizedBox(height: 12),
                  Expanded(child: challengeTile),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
