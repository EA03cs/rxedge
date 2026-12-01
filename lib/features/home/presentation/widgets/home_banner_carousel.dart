import 'dart:async';
import 'package:flutter/material.dart';
import '../../../challenges/presentation/screens/challenges_screen.dart';
import '../../../feedback/presentation/screens/feedback_screen.dart';
import '../../../library/presentation/screens/library_screen.dart';
import '../../../../app/theme/theme.dart';
import '../../domain/entities/home_dashboard_entity.dart';
import 'home_bento.dart';

/// Auto-advancing, swipeable banner carousel with page dots.
///
/// Banners come from the dashboard (HomeBanner rows with placement
/// "carousel"). With none, debug builds show a single bundled default banner
/// (see rxHomeDebugPlaceholders); release builds show nothing.
/// Auto-advance pauses while the user touches it and is off when the system
/// asks for reduced motion.
class HomeBannerCarousel extends StatefulWidget {
  final List<HomeBannerEntity> banners;
  final Duration interval;
  const HomeBannerCarousel({
    super.key,
    required this.banners,
    this.interval = const Duration(seconds: 5),
  });

  /// Bundled default shown only in debug builds when the dashboard has no
  /// carousel banners, so demos never look empty. Never used in release.
  static const defaultBanner = HomeBannerEntity(
    imageUrl: '',
    title: 'Welcome to Mentholatum',
    subtitle: 'Learn, practise and stay sharp with every visit.',
  );

  @override
  State<HomeBannerCarousel> createState() => _HomeBannerCarouselState();
}

class _HomeBannerCarouselState extends State<HomeBannerCarousel> {
  late final PageController _controller =
      PageController(viewportFraction: 0.92);
  Timer? _timer;
  int _page = 0;
  bool _touching = false;

  List<HomeBannerEntity> get _items => widget.banners.isEmpty
      ? (rxHomeDebugPlaceholders ? const [HomeBannerCarousel.defaultBanner] : widget.banners)
      : widget.banners;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _restart();
  }

  @override
  void didUpdateWidget(covariant HomeBannerCarousel old) {
    super.didUpdateWidget(old);
    if (_page >= _items.length) _page = 0;
    _restart();
  }

  void _restart() {
    _timer?.cancel();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce || _items.length < 2) return;
    _timer = Timer.periodic(widget.interval, (_) {
      if (_touching || !_controller.hasClients) return;
      final next = (_page + 1) % _items.length;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _open(String? route) {
    final r = (route ?? '').toLowerCase();
    Widget? w;
    if (r.contains('library')) {
      w = const LibraryScreen();
    } else if (r.contains('quiz')) {
      w = const ChallengesScreen(initialTabIndex: 1);
    } else if (r.contains('challenge')) {
      w = const ChallengesScreen(initialTabIndex: 0);
    } else if (r.contains('feedback') || r.contains('voice')) {
      w = const FeedbackScreen();
    }
    if (w == null) return;
    final page = w;
    Navigator.of(context, rootNavigator: true)
        .push<void>(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      children: [
        SizedBox(
          height: 172,
          child: Listener(
            onPointerDown: (_) => _touching = true,
            onPointerUp: (_) => _touching = false,
            onPointerCancel: (_) => _touching = false,
            child: PageView.builder(
              controller: _controller,
              itemCount: items.length,
              onPageChanged: (i) => setState(() => _page = i),
              itemBuilder: (context, i) => Padding(
                padding: const EdgeInsetsDirectional.symmetric(horizontal: 5),
                child: _BannerCard(
                  banner: items[i],
                  onTap: () => _open(items[i].targetRoute),
                ),
              ),
            ),
          ),
        ),
        if (items.length > 1) ...[
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < items.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == _page ? 18 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: i == _page
                        ? context.rxColors.primary
                        : context.rxColors.primary.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _BannerCard extends StatelessWidget {
  final HomeBannerEntity banner;
  final VoidCallback onTap;
  const _BannerCard({required this.banner, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final hasButton = (banner.buttonLabel ?? '').trim().isNotEmpty;
    final hasTitle = (banner.title ?? '').trim().isNotEmpty;
    final hasSub = (banner.subtitle ?? '').trim().isNotEmpty;
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Stack(
        fit: StackFit.expand,
        children: [
          HomePhoto(
            url: banner.imageUrl.isEmpty ? null : banner.imageUrl,
            asset: 'assets/images/1-home_header.jpg',
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  const Color(0xFF00305A).withValues(alpha: 0.92),
                  context.rxColors.primary.withValues(alpha: 0.45),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 80, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (hasTitle)
                  Text(
                    banner.title!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                    ),
                  ),
                if (hasSub) ...[
                  const SizedBox(height: 6),
                  Text(
                    banner.subtitle!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFFE3EEF8),
                      fontSize: 12.5,
                      height: 1.3,
                    ),
                  ),
                ],
                if (hasButton) ...[
                  const SizedBox(height: 10),
                  Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: onTap,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 7),
                        child: Text(
                          banner.buttonLabel!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: context.rxColors.primary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
