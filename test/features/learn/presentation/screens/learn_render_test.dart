import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:rxedge/features/learn/domain/entities/learning_entities.dart';
import 'package:rxedge/features/learn/presentation/controllers/learn_controller.dart';
import 'package:rxedge/features/learn/presentation/screens/learn_screen.dart';

import '../../../../support/render_harness.dart';
import '../../../../support/rohto_seed_data.dart';

class _Fake extends LearnController {
  @override
  Future<List<ProductLearningEntity>> build() async =>
      RohtoSeedData.products.map((p) => p.toDomain()).toList();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  const tag = String.fromEnvironment('RX_TAG', defaultValue: 'learn');

  for (final cfg in [(390.0, 1.0), (320.0, 1.0), (320.0, 1.3)]) {
    final w = cfg.$1;
    final scale = cfg.$2;
    testWidgets('product navigator at ${w.toInt()} x$scale', (tester) async {
      await loadRenderFonts();
      FlutterError.onError = (d) => debugPrint('ERR: ${d.toString()}');
      await renderAt(
        tester,
        renderApp(
          Builder(
            builder: (c) => MediaQuery(
              data: MediaQuery.of(
                c,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: const LearnScreen(),
            ),
          ),
          overrides: [learnControllerProvider.overrideWith(_Fake.new)],
        ),
        name: '${tag}_list${scale == 1.0 ? '' : 'x13'}',
        width: w,
      );
      final e = tester.takeException();
      if (e != null) debugPrint('EXC: ${e.toString().split("\n").take(12).join(" | ")}');
      expect(e, isNull);
    });
  }
}
