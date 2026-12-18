import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:rxedge/features/learn/presentation/screens/product_clip_screen.dart';
import 'package:rxedge/features/learn/presentation/screens/product_learning_screen.dart';

import '../../../../support/fake_clip_controller.dart';
import '../../../../support/render_harness.dart';
import '../../../../support/rohto_seed_data.dart';

/// Renders the clip UI the rep actually sees: the entry point on the product
/// page, then the player's loading, error and ready stages.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  testWidgets('product page with the clip entry point', (tester) async {
    await loadRenderFonts();
    final product = RohtoSeedData.products.first.toDomain().copyWith(
      kind: 'Eye drops',
      packSize: '10 mL',
      technologyTag: 'Tearshield\u2122 Technology',
      videoUrl: 'https://rxedge.agro-plus.net/uploads/products/clip_demo.mp4',
    );
    await renderAt(
      tester,
      renderApp(ProductLearningScreen(product: product)),
      name: 'product_clip_entry',
      width: 390,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('clip player: loading', (tester) async {
    await loadRenderFonts();
    final controller = FakeClipController(
      initializeDelay: const Duration(seconds: 2),
    );
    await renderAt(
      tester,
      renderApp(
        ProductClipScreen(
          productName: 'RxEdge 20 mg',
          videoUrl: 'https://rxedge.agro-plus.net/uploads/products/clip_demo.mp4',
          createController: (_) => controller,
        ),
      ),
      name: 'product_clip_loading',
      width: 390,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('clip player: ready, paused on the first frame', (tester) async {
    await loadRenderFonts();
    final controller = FakeClipController();
    await renderAt(
      tester,
      renderApp(
        ProductClipScreen(
          productName: 'RxEdge 20 mg',
          videoUrl: 'https://rxedge.agro-plus.net/uploads/products/clip_demo.mp4',
          createController: (_) => controller,
        ),
      ),
      name: 'product_clip_ready',
      width: 390,
    );
    expect(controller.playCalls, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('clip player: failure with retry', (tester) async {
    await loadRenderFonts();
    final controller = FakeClipController(failInitialize: true);
    await renderAt(
      tester,
      renderApp(
        ProductClipScreen(
          productName: 'RxEdge 20 mg',
          videoUrl: 'https://rxedge.agro-plus.net/uploads/products/clip_demo.mp4',
          createController: (_) => controller,
        ),
      ),
      name: 'product_clip_error',
      width: 390,
    );
    expect(tester.takeException(), isNull);
  });
}
