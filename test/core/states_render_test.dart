import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:rxedge/core/components/empty_state.dart';
import 'package:rxedge/core/components/error_state.dart';
import 'package:rxedge/core/components/offline_banner.dart';

import '../support/render_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  const tag = String.fromEnvironment('RX_TAG', defaultValue: 'states');

  for (final cfg in [(390.0, 1.0), (320.0, 1.3)]) {
    testWidgets('states at ${cfg.$1.toInt()} x${cfg.$2}', (tester) async {
      await loadRenderFonts();
      await renderAt(
        tester,
        renderApp(
          Builder(
            builder: (c) => MediaQuery(
              data: MediaQuery.of(
                c,
              ).copyWith(textScaler: TextScaler.linear(cfg.$2)),
              child: Scaffold(
                backgroundColor: Colors.transparent,
                body: SafeArea(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        const OfflineBanner(),
                        const EmptyState(
                          title: 'No materials here yet',
                          description:
                              "Marketing hasn't added any for this product.",
                        ),
                        ErrorState(
                          title: "Couldn't load this page",
                          description: 'Check your connection and try again.',
                          onRetry: () {},
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        name: '${tag}_states${cfg.$2 == 1.0 ? '' : 'x13'}',
        width: cfg.$1,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
