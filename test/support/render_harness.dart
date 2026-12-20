import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rxedge/app/l10n/l10n.dart';
import 'package:rxedge/app/theme/theme.dart';
import 'package:rxedge/core/widgets/rx_backdrop.dart';
import 'package:google_fonts/google_fonts.dart';

/// Directory render PNGs are written to. Override with RX_RENDER_DIR.
String get renderDir => Platform.environment['RX_RENDER_DIR'] ?? '/tmp/renders';

/// Loads real fonts (Fraunces, Inter, Material icons, Lucide) so renders are
/// readable. Font files come from RX_FONT_DIR (defaults to /tmp/fonts); when
/// missing, tests still run with the default test font.
Future<void> loadRenderFonts() async {
  // Never fetch fonts over the network in a render: the bundled files below are
  // registered under both the plain and the per-weight family names.
  GoogleFonts.config.allowRuntimeFetching = false;
  final dir = Platform.environment['RX_FONT_DIR'] ?? '/tmp/fonts';
  Future<void> load(String family, String file) async {
    final f = File('$dir/$file');
    if (!f.existsSync()) return;
    final loader = FontLoader(family)
      ..addFont(Future.value(ByteData.view(f.readAsBytesSync().buffer)));
    await loader.load();
  }

  for (final v in ['regular', '500', '600', '700', '800']) {
    await load('Fraunces_$v', 'fraunces.ttf');
  }
  for (final v in ['regular', '500', '600', '700', '800']) {
    await load('Inter_$v', 'inter.ttf');
  }
  await load('Inter', 'inter.ttf');
  const poppins = {
    'regular': 'Poppins-Regular.ttf',
    '500': 'Poppins-Medium.ttf',
    '600': 'Poppins-SemiBold.ttf',
    '700': 'Poppins-Bold.ttf',
    '800': 'Poppins-Bold.ttf',
  };
  for (final e in poppins.entries) {
    await load('Poppins_${e.key}', e.value);
  }
  // GoogleFonts.poppins()/fraunces() set the plain family names, so the same
  // files must also be registered under them or the text falls back to the
  // test font and renders as solid boxes.
  for (final weight in ['400', '500', '600', '700']) {
    await load('Poppins', 'Poppins-$weight.ttf');
  }
  await load('Fraunces', 'Fraunces-400.ttf');
  await load('Fraunces', 'Fraunces-600.ttf');
  // Text with no family of its own uses the default family, which is the test
  // font (solid boxes) unless a real font is registered under it.
  for (final weight in ['400', '500', '600', '700']) {
    await load('Roboto', 'Poppins-$weight.ttf');
  }
  await load('Inter', 'inter.ttf');
  await load('packages/lucide_icons/Lucide', 'lucide.ttf');
  await load('MaterialIcons', 'MaterialIcons-Regular.otf');
}

Widget renderApp(
  Widget child, {
  List<Override> overrides = const [],
  bool dark = false,
}) {
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: _renderTheme(dark),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, w) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(_textScale)),
        child: w!,
      ),
      home: RepaintBoundary(
        key: _boundaryKey,
        child: RxBackdrop(child: child),
      ),
    ),
  );
}

final _boundaryKey = GlobalKey();

/// The app theme, with the text family pinned to the bundled Poppins. Without
/// this, text that carries no family of its own is drawn by the test framework's
/// built-in font, which paints every glyph as a solid box.
ThemeData _renderTheme(bool dark) {
  final base = dark ? RxTheme.dark() : RxTheme.light();
  return base.copyWith(
    textTheme: base.textTheme.apply(fontFamily: 'Poppins'),
    primaryTextTheme: base.primaryTextTheme.apply(fontFamily: 'Poppins'),
  );
}

/// Text scale for renders: `--dart-define=RX_TEXT_SCALE=1.3`.
final double _textScale = double.parse(
  const String.fromEnvironment('RX_TEXT_SCALE', defaultValue: '1.0'),
);

/// Pumps [app] at [width] x [height] logical px and saves
/// `<renderDir>/<name>_<width>.png`.
Future<void> renderAt(
  WidgetTester tester,
  Widget app, {
  required String name,
  required double width,
  double height = 844,
  Future<void> Function(WidgetTester tester)? beforeCapture,
}) async {
  tester.view.physicalSize = Size(width * 2, height * 2);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(app);
  await tester.pump(const Duration(milliseconds: 100));
  if (beforeCapture != null) await beforeCapture(tester);
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 300)),
  );
  await tester.pump(const Duration(milliseconds: 600));
  await tester.runAsync(() async {
    final boundary =
        _boundaryKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1.0);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    Directory(renderDir).createSync(recursive: true);
    File(
      '$renderDir/${name}_${width.toInt()}.png',
    ).writeAsBytesSync(bytes!.buffer.asUint8List());
  });
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 2));
}
