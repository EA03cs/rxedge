import 'package:flutter/widgets.dart';
import 'package:video_player/video_player.dart';

/// A controller that never touches a real player: it answers initialize() with
/// a known size and duration (or fails on demand) and records what the screen
/// asked it to do. Shared by the clip tests and the clip renders.
class FakeClipController extends VideoPlayerController {
  FakeClipController({
    this.failInitialize = false,
    this.initializeDelay = Duration.zero,
  }) : super.networkUrl(Uri.parse('https://example.com/clip.mp4'));

  bool failInitialize;
  final Duration initializeDelay;
  int initializeCalls = 0;
  int playCalls = 0;
  int pauseCalls = 0;
  bool disposed = false;

  @override
  Future<void> initialize() async {
    initializeCalls++;
    if (initializeDelay > Duration.zero) {
      await Future<void>.delayed(initializeDelay);
    }
    if (failInitialize) {
      throw Exception('network down');
    }
    value = const VideoPlayerValue(
      duration: Duration(seconds: 20),
      size: Size(1280, 720),
      isInitialized: true,
    );
  }

  @override
  Future<void> setLooping(bool looping) async {}

  @override
  Future<void> play() async {
    playCalls++;
    value = value.copyWith(isPlaying: true);
  }

  @override
  Future<void> pause() async {
    pauseCalls++;
    value = value.copyWith(isPlaying: false);
  }

  @override
  Future<void> seekTo(Duration position) async {
    value = value.copyWith(position: position);
  }

  @override
  Future<void> dispose() async {
    disposed = true;
    await super.dispose();
  }
}
