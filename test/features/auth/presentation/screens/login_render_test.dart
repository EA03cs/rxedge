import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:rxedge/features/auth/presentation/screens/login_screen.dart';

import '../../../../support/render_harness.dart';

void main() {
  testWidgets('login renders at 390', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await loadRenderFonts();
    Widget app() => renderApp(
          Builder(
            builder: (c) => MediaQuery(
              data: MediaQuery.of(c).copyWith(
                padding: const EdgeInsets.only(top: 44),
              ),
              child: const LoginScreen(),
            ),
          ),
        );
    await renderAt(tester, app(), name: 'login', width: 390);
  });


  testWidgets('login dark renders at 390', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await loadRenderFonts();
    Widget app() => renderApp(
          Builder(
            builder: (c) => MediaQuery(
              data: MediaQuery.of(c).copyWith(
                padding: const EdgeInsets.only(top: 44),
              ),
              child: const LoginScreen(),
            ),
          ),
          dark: true,
        );
    await renderAt(tester, app(), name: 'login_dark', width: 390);
  });
}
