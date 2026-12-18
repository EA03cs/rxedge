import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:video_player/video_player.dart';

import '../../../../app/theme/theme.dart';
import '../../../../core/network/url_resolver.dart';

/// Builds the video controller. Tests inject a fake so the screen's states can
/// be exercised without a real player.
typedef ProductClipControllerFactory = VideoPlayerController Function(Uri uri);

enum ProductClipFailure { none, unavailable, playback }

/// Plays one short product clip.
///
/// The rep reaches this screen only by tapping the clip on the product page, so
/// the player never autoplays on its own: it loads the first frame, shows a play
/// button, and waits. A clip that cannot load shows a plain message with a
/// retry instead of a broken black box.
class ProductClipScreen extends StatefulWidget {
  final String productName;
  final String? videoUrl;
  final ProductClipControllerFactory? createController;

  const ProductClipScreen({
    super.key,
    required this.productName,
    required this.videoUrl,
    this.createController,
  });

  @override
  State<ProductClipScreen> createState() => _ProductClipScreenState();
}

class _ProductClipScreenState extends State<ProductClipScreen> {
  VideoPlayerController? _controller;
  ProductClipFailure _failure = ProductClipFailure.none;
  bool _loading = true;
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Uri? _resolveUri() {
    final raw = (widget.videoUrl ?? '').trim();
    if (raw.isEmpty) return null;
    final resolved = UrlResolver.resolve(raw) ?? raw;
    final uri = Uri.tryParse(resolved);
    if (uri == null) return null;
    if (uri.scheme != 'http' && uri.scheme != 'https') return null;
    if (uri.host.isEmpty) return null;
    return uri;
  }

  Future<void> _load() async {
    final uri = _resolveUri();
    if (uri == null) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failure = ProductClipFailure.unavailable;
      });
      return;
    }

    final previous = _controller;
    _controller = null;
    await previous?.dispose();

    if (mounted) {
      setState(() {
        _loading = true;
        _failure = ProductClipFailure.none;
        _playing = false;
      });
    }

    final controller =
        widget.createController?.call(uri) ?? VideoPlayerController.networkUrl(uri);
    try {
      await controller.initialize().timeout(const Duration(seconds: 20));
      await controller.setLooping(false);
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _loading = false;
        _failure = ProductClipFailure.none;
      });
    } catch (_) {
      await controller.dispose();
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failure = ProductClipFailure.playback;
      });
    }
  }

  Future<void> _toggle() async {
    final controller = _controller;
    if (controller == null) return;
    if (controller.value.isPlaying) {
      await controller.pause();
    } else {
      if (controller.value.position >= controller.value.duration) {
        await controller.seekTo(Duration.zero);
      }
      await controller.play();
    }
    if (!mounted) return;
    setState(() => _playing = controller.value.isPlaying);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.rxColors.background,
      appBar: AppBar(
        backgroundColor: context.rxColors.background,
        surfaceTintColor: Colors.transparent,
        title: Text(
          widget.productName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: RxTypography.display(17, color: context.rxColors.textPrimary),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _stage(context),
              const SizedBox(height: 16),
              Text(
                'Product clip',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                  color: context.rxColors.textTertiary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.productName,
                style: RxTypography.display(
                  18,
                  color: context.rxColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stage(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Container(
        color: const Color(0xFF0B1220),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: _loading
              ? _loadingState()
              : _failure == ProductClipFailure.none
                  ? _playerState(context)
                  : _errorState(),
        ),
      ),
    );
  }

  Widget _loadingState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 26,
            height: 26,
            child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white70),
          ),
          const SizedBox(height: 12),
          const Text(
            'Loading clip\u2026',
            style: TextStyle(color: Colors.white70, fontSize: 12.5),
          ),
        ],
      ),
    );
  }

  Widget _errorState() {
    final unavailable = _failure == ProductClipFailure.unavailable;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              unavailable ? LucideIcons.videoOff : LucideIcons.wifiOff,
              size: 26,
              color: Colors.white70,
            ),
            const SizedBox(height: 10),
            Text(
              unavailable ? 'This clip is not available right now.' : 'This clip could not play',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (!unavailable) ...[
              const SizedBox(height: 4),
              Text(
                'Check your connection and try again.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 11.5),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: _load,
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                child: Text('Try again'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _playerState(BuildContext context) {
    final controller = _controller!;
    return Stack(
      fit: StackFit.expand,
      children: [
        FittedBox(
          fit: BoxFit.contain,
          child: SizedBox(
            width: controller.value.size.width == 0
                ? 16
                : controller.value.size.width,
            height: controller.value.size.height == 0
                ? 9
                : controller.value.size.height,
            child: VideoPlayer(controller),
          ),
        ),
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _toggle,
            child: Container(
              color: Colors.black.withValues(alpha: _playing ? 0.0 : 0.22),
              alignment: Alignment.center,
              child: AnimatedOpacity(
                opacity: _playing ? 0.0 : 1.0,
                duration: const Duration(milliseconds: 150),
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    LucideIcons.play,
                    size: 24,
                    color: Color(0xFF0B1220),
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: VideoProgressIndicator(
            controller,
            allowScrubbing: true,
            colors: const VideoProgressColors(
              playedColor: Colors.white,
              bufferedColor: Colors.white24,
              backgroundColor: Colors.white12,
            ),
          ),
        ),
        Positioned(
          left: 10,
          bottom: 12,
          child: Semantics(
            label: _playing ? 'Pause clip' : 'Play clip',
            child: Text(
              _playing ? 'Pause clip' : 'Play clip',
              style: const TextStyle(color: Colors.white70, fontSize: 10.5),
            ),
          ),
        ),
      ],
    );
  }
}
