import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rxedge/features/learn/presentation/screens/product_clip_screen.dart';

import '../../../../support/fake_clip_controller.dart';
import '../../../../support/render_harness.dart';

Widget _screen({
  String? url = 'https://example.com/clip.mp4',
  FakeClipController Function()? factory,
}) {
  return renderApp(
    ProductClipScreen(
      productName: 'RxEdge 20 mg',
      videoUrl: url,
      createController: (_) => factory?.call() ?? FakeClipController(),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('loads the clip paused: no autoplay when the screen opens', (tester) async {
    final controller = FakeClipController(
      initializeDelay: const Duration(milliseconds: 40),
    );
    await tester.pumpWidget(_screen(factory: () => controller));
    await tester.pump();

    // Loading state first, with a plain-language label.
    expect(find.text('Loading clip…'), findsOneWidget);

    await tester.pumpAndSettle();

    expect(controller.initializeCalls, 1);
    expect(controller.playCalls, 0, reason: 'the clip must never start on its own');
    expect(controller.value.isPlaying, isFalse);
    expect(find.byIcon(Icons.play_arrow), findsNothing); // lucide, not material
    expect(find.text('Play clip'), findsOneWidget);
  });

  testWidgets('tapping the stage plays, tapping again pauses', (tester) async {
    final controller = FakeClipController();
    await tester.pumpWidget(_screen(factory: () => controller));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(GestureDetector).first);
    await tester.pumpAndSettle();
    expect(controller.playCalls, 1);
    expect(controller.value.isPlaying, isTrue);

    await tester.tap(find.byType(GestureDetector).first);
    await tester.pumpAndSettle();
    expect(controller.pauseCalls, 1);
    expect(controller.value.isPlaying, isFalse);
  });

  testWidgets('a clip that will not load shows the error state and retries', (tester) async {
    var attempt = 0;
    final failing = FakeClipController(failInitialize: true);
    final working = FakeClipController();
    await tester.pumpWidget(_screen(factory: () => attempt++ == 0 ? failing : working));
    await tester.pumpAndSettle();

    expect(find.text('This clip could not play'), findsOneWidget);
    expect(find.text('Check your connection and try again.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);

    // The retry builds a fresh controller that works this time.
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(failing.initializeCalls, 1);
    expect(working.initializeCalls, 1);
    expect(find.text('Play clip'), findsOneWidget);
    expect(find.text('This clip could not play'), findsNothing);
  });

  testWidgets('an unusable clip link says so instead of showing a black box', (tester) async {
    await tester.pumpWidget(_screen(url: '   '));
    await tester.pumpAndSettle();

    expect(find.text('This clip is not available right now.'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('leaving the screen releases the player', (tester) async {
    final controller = FakeClipController();
    await tester.pumpWidget(_screen(factory: () => controller));
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    expect(controller.disposed, isTrue);
  });
}
