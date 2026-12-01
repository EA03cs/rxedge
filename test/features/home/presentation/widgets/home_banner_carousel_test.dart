import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rxedge/features/home/domain/entities/home_dashboard_entity.dart';
import 'package:rxedge/features/home/presentation/widgets/home_banner_carousel.dart';
import 'package:rxedge/features/home/presentation/widgets/home_bento.dart';

Widget _wrap(Widget c, {bool reduce = false}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(
            size: const Size(360, 640), disableAnimations: reduce),
        child: Scaffold(body: c),
      ),
    );

void main() {
  const banners = [
    HomeBannerEntity(imageUrl: 'x', title: 'One', subtitle: 'Sub one', buttonLabel: 'Open', placement: 'carousel'),
    HomeBannerEntity(imageUrl: 'y', title: 'Two', placement: 'carousel'),
  ];

  testWidgets('debug shows the bundled default banner when empty; release shows nothing', (tester) async {
    // Widget tests run with kDebugMode = true, the demo behavior.
    await tester.pumpWidget(_wrap(const HomeBannerCarousel(banners: [])));
    expect(find.text('Welcome to Mentholatum'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());

    rxHomeDebugPlaceholders = false;
    addTearDown(() => rxHomeDebugPlaceholders = true);
    await tester.pumpWidget(_wrap(const HomeBannerCarousel(banners: [])));
    expect(find.byType(PageView), findsNothing);
    expect(find.text('Welcome to Mentholatum'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('auto-advances, and does not when reduced motion is on', (tester) async {
    await tester.pumpWidget(_wrap(const HomeBannerCarousel(banners: banners, interval: Duration(seconds: 1))));
    expect(find.text('One'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Two'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());

    await tester.pumpWidget(_wrap(const HomeBannerCarousel(banners: banners, interval: Duration(seconds: 1)), reduce: true));
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('One'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('pauses while touched', (tester) async {
    await tester.pumpWidget(_wrap(const HomeBannerCarousel(banners: banners, interval: Duration(seconds: 1))));
    final g = await tester.startGesture(tester.getCenter(find.text('One')));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('One'), findsOneWidget);
    await g.up();
    await tester.pumpWidget(const SizedBox());
  });
}
