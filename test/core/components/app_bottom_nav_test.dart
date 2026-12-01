import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rxedge/core/components/app_bottom_nav.dart';

void main() {
  const items = [
    NavItemData(
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      label: 'Home',
    ),
    NavItemData(
      icon: Icons.school_outlined,
      activeIcon: Icons.school_rounded,
      label: 'Product Navigator',
    ),
    NavItemData(
      icon: Icons.folder_outlined,
      activeIcon: Icons.folder_rounded,
      label: 'Marketing Hub',
    ),
    NavItemData(
      icon: Icons.emoji_events_outlined,
      activeIcon: Icons.emoji_events_rounded,
      label: 'Eye-Know Challenges',
    ),
    NavItemData(
      icon: Icons.chat_bubble_outline_rounded,
      activeIcon: Icons.chat_bubble_rounded,
      label: 'Rep Voice',
    ),
  ];

  Widget buildNavHarness({
    required double width,
    double height = 800.0,
    double textScale = 1.0,
    TextDirection textDirection = TextDirection.ltr,
    int currentIndex = 0,
    ValueChanged<int>? onTap,
    ThemeData? theme,
  }) {
    return MaterialApp(
      theme: theme,
      home: Directionality(
        textDirection: textDirection,
        child: MediaQuery(
          data: MediaQueryData(
            size: Size(width, height),
            textScaler: TextScaler.linear(textScale),
          ),
          child: Scaffold(
            bottomNavigationBar: AppBottomNav(
              currentIndex: currentIndex,
              onTap: onTap ?? (_) {},
              items: items,
            ),
          ),
        ),
      ),
    );
  }

  group('AppBottomNav Figma pill style', () {
    testWidgets('shows label only on the selected tab', (tester) async {
      await tester.pumpWidget(buildNavHarness(width: 390.0));
      await tester.pumpAndSettle();

      expect(find.text('Home'), findsOneWidget);
      // Unselected tabs are icon-only: their labels are not visible text.
      expect(find.text('Product Navigator'), findsNothing);
      expect(find.text('Marketing Hub'), findsNothing);
      expect(find.text('Eye-Know Challenges'), findsNothing);
      expect(find.text('Rep Voice'), findsNothing);
    });

    testWidgets('every tab label renders when that tab is selected', (
      tester,
    ) async {
      const labels = [
        'Home',
        'Product Navigator',
        'Marketing Hub',
        'Eye-Know Challenges',
        'Rep Voice',
      ];
      for (var i = 0; i < labels.length; i++) {
        await tester.pumpWidget(
          buildNavHarness(width: 390.0, currentIndex: i),
        );
        await tester.pumpAndSettle();
        expect(find.text(labels[i]), findsOneWidget, reason: labels[i]);
      }
    });

    testWidgets('unselected tabs keep their labels for semantics', (
      tester,
    ) async {
      await tester.pumpWidget(buildNavHarness(width: 390.0));
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel('Product Navigator'), findsOneWidget);
      expect(find.bySemanticsLabel('Marketing Hub'), findsOneWidget);
      expect(find.bySemanticsLabel('Eye-Know Challenges'), findsOneWidget);
      expect(find.bySemanticsLabel('Rep Voice'), findsOneWidget);
    });

    testWidgets('long selected label fits on compact 360dp screen', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        buildNavHarness(width: 360.0, currentIndex: 3),
      );
      await tester.pumpAndSettle();

      expect(find.text('Eye-Know Challenges'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('works without overflow on small 320dp screen width', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        buildNavHarness(width: 320.0, currentIndex: 3),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('works without overflow at 1.3x text scale', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        buildNavHarness(width: 360.0, textScale: 1.3, currentIndex: 3),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('works in RTL directionality', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        buildNavHarness(
          width: 390.0,
          textDirection: TextDirection.rtl,
          currentIndex: 3,
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Eye-Know Challenges'), findsOneWidget);
    });

    testWidgets('works in dark mode without overflow', (tester) async {
      await tester.pumpWidget(
        buildNavHarness(
          width: 390.0,
          currentIndex: 3,
          theme: ThemeData.dark(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Eye-Know Challenges'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tapping an unselected tab icon invokes onTap', (tester) async {
      var selected = 0;
      await tester.pumpWidget(
        buildNavHarness(
          width: 390.0,
          onTap: (index) => selected = index,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.emoji_events_outlined));
      await tester.pumpAndSettle();

      expect(selected, 3);
    });
  });
}
