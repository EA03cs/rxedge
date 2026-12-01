import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../support/rohto_seed_data.dart';
import 'package:rxedge/features/learn/presentation/screens/product_learning_screen.dart';

import '../../../../support/render_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  const tag = String.fromEnvironment('RX_TAG', defaultValue: 'product_detail');

  for (final w in [390.0, 360.0]) {
    for (final tab in [0, 1, 2]) {
      testWidgets('product detail tab $tab at ${w.toInt()}', (tester) async {
        await loadRenderFonts();
        final product = RohtoSeedData.products.first.toDomain().copyWith(
          kind: 'Eye drops',
          packSize: '10 mL',
          technologyTag: 'Tearshield\u2122 Technology',
        );
        await renderAt(
          tester,
          renderApp(ProductLearningScreen(product: product, initialTab: tab)),
          name: '${tag}_tab$tab',
          width: w,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }
}
