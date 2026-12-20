import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../app/l10n/l10n.dart';
import '../../../../app/theme/theme.dart';
import '../../../../core/widgets/rx_network_image.dart';
import '../../../learn/presentation/screens/product_clip_screen.dart';
import '../../domain/entities/home_dashboard_entity.dart';
import 'home_clip_badge.dart';
import 'home_targets.dart';

/// Home "Product spotlight" when the dashboard picked the banner.
///
/// The admin chooses the product, the image and the wording, so this widget
/// renders exactly what was picked instead of the newest active product. A
/// product with a short clip gets a play affordance: tapping plays the clip,
/// otherwise the tap follows the banner's target.
class HomeSpotlightBanner extends ConsumerStatefulWidget {
  final List<HomeBannerEntity> banners;

  const HomeSpotlightBanner({super.key, required this.banners});

  @override
  ConsumerState<HomeSpotlightBanner> createState() => _HomeSpotlightBannerState();
}

class _HomeSpotlightBannerState extends ConsumerState<HomeSpotlightBanner> {
  final PageController _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _open(BuildContext context, HomeBannerEntity banner) {
    if (banner.hasVideo) {
      Navigator.of(context, rootNavigator: true).push<void>(
        MaterialPageRoute(
          builder: (_) => ProductClipScreen(
            productName: banner.productName ?? banner.title ?? '',
            videoUrl: banner.productVideoUrl,
          ),
        ),
      );
      return;
    }
    openHomeTarget(
      context,
      ref,
      targetType: banner.targetType,
      targetId: banner.targetId,
      targetRoute: banner.targetRoute,
    );
  }

  @override
  Widget build(BuildContext context) {
    final banners = widget.banners;
    if (banners.isEmpty) return const SizedBox.shrink();

    final colors = context.rxColors;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: RxSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            context.l10n.homeProductSpotlight,
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: RxSpacing.s10),
          SizedBox(
            height: 196,
            child: PageView.builder(
              controller: _controller,
              itemCount: banners.length,
              onPageChanged: (i) => setState(() => _page = i),
              itemBuilder: (context, i) => _banner(context, banners[i]),
            ),
          ),
          if (banners.length > 1) ...[
            const SizedBox(height: RxSpacing.s8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < banners.length; i++)
                  Container(
                    width: i == _page ? 18 : 6,
                    height: 6,
                    margin: const EdgeInsetsDirectional.only(end: 4),
                    decoration: BoxDecoration(
                      color: i == _page
                          ? colors.primary
                          : colors.textSecondary.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _banner(BuildContext context, HomeBannerEntity banner) {
    final colors = context.rxColors;
    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(RxRadii.card),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _open(context, banner),
        child: Stack(
          fit: StackFit.expand,
          children: [
            RxNetworkImage(
              imageUrl: banner.imageUrl,
              fit: BoxFit.cover,
              fallbackColor: colors.surface,
              fallbackBackground: colors.surface,
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.72),
                  ],
                ),
              ),
            ),
            if (banner.hasVideo)
              const PositionedDirectional(
                top: 12,
                end: 12,
                child: ClipPlayBadge(size: 30),
              ),
            PositionedDirectional(
              start: 14,
              end: 14,
              bottom: 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if ((banner.title ?? '').trim().isNotEmpty)
                    Text(
                      banner.title!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: RxTypography.display(19, color: Colors.white),
                    ),
                  if ((banner.subtitle ?? '').trim().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      banner.subtitle!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.88),
                        fontSize: 12.5,
                        height: 1.25,
                      ),
                    ),
                  ],
                  if ((banner.buttonLabel ?? '').trim().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: RxRadii.borderPill,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (banner.hasVideo) ...[
                            Icon(
                              LucideIcons.play,
                              size: 13,
                              color: colors.primary,
                            ),
                            const SizedBox(width: 4),
                          ],
                          Text(
                            banner.buttonLabel!,
                            style: TextStyle(
                              color: colors.primary,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
