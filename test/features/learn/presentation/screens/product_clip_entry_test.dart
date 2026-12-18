import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:rxedge/features/learn/domain/entities/learning_entities.dart';
import 'package:rxedge/features/learn/presentation/screens/product_clip_screen.dart';
import 'package:rxedge/features/learn/presentation/screens/product_learning_screen.dart';

import '../../../../support/render_harness.dart';
import '../../../../support/rohto_seed_data.dart';

ProductLearningEntity _product({String? videoUrl}) =>
    RohtoSeedData.products.first.toDomain().copyWith(
      kind: 'Eye drops',
      packSize: '10 mL',
      videoUrl: videoUrl,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  testWidgets('a product with a clip shows the watch button', (tester) async {
    await tester.pumpWidget(
      renderApp(
        ProductLearningScreen(
          product: _product(videoUrl: 'https://example.com/clip.mp4'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Watch product clip'), findsOneWidget);
  });

  testWidgets('a product with no clip shows no button (legacy product)', (tester) async {
    await tester.pumpWidget(renderApp(ProductLearningScreen(product: _product())));
    await tester.pumpAndSettle();

    expect(find.text('Watch product clip'), findsNothing);
  });

  testWidgets('a blank clip link is treated as no clip', (tester) async {
    await tester.pumpWidget(
      renderApp(ProductLearningScreen(product: _product(videoUrl: '   '))),
    );
    await tester.pumpAndSettle();

    expect(find.text('Watch product clip'), findsNothing);
  });

  testWidgets('tapping the button opens the clip player', (tester) async {
    await tester.pumpWidget(
      renderApp(
        ProductLearningScreen(
          product: _product(videoUrl: 'https://example.com/clip.mp4'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Watch product clip'));
    // The route transition plus the player's own loading frame: pump fixed
    // frames rather than settling, because a real player has no platform here
    // and the loading spinner never settles.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(ProductClipScreen), findsOneWidget);
    // The player opens on its stage, never by playing.
    expect(find.text('Product clip'), findsOneWidget);
  });
}
