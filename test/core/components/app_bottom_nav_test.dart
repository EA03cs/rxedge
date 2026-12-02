import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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

  group('AppBottomNav always-visible labels', () {
    testWidgets('renders all 5 tab labels always, selected or not', (
      tester,
    ) async {
      await tester.pumpWidget(buildNavHarness(width: 390.0));
      await tester.pumpAndSettle();

      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Product Navigator'), findsOneWidget);
      expect(find.text('Marketing Hub'), findsOneWidget);
      expect(find.text('Eye-Know Challenges'), findsOneWidget);
      expect(find.text('Rep Voice'), findsOneWidget);
    });

    testWidgets('all labels render for every selected index', (tester) async {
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
        for (final label in labels) {
          expect(find.text(label), findsOneWidget, reason: '$label @ $i');
        }
      }
    });

    testWidgets('Eye-Know Challenges wraps to 2 lines on compact screen', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildNavHarness(width: 360.0));
      await tester.pumpAndSettle();

      final renderParagraph = tester.renderObject<RenderParagraph>(
        find.text('Eye-Know Challenges'),
      );
      // A single line of 9.5pt text is ~11px tall. 2 lines are > 18px tall.
      expect(
        renderParagraph.size.height,
        greaterThan(18.0),
        reason:
            'Eye-Know Challenges should wrap to two lines instead of clipping',
      );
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

    testWidgets('tapping a tab label invokes onTap', (tester) async {
      var selected = 0;
      await tester.pumpWidget(
        buildNavHarness(
          width: 390.0,
          onTap: (index) => selected = index,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Eye-Know Challenges'));
      await tester.pumpAndSettle();

      expect(selected, 3);
    });

    testWidgets('pill border stays compact when bottom system inset is present', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(390, 844),
              padding: EdgeInsets.only(bottom: 24.0),
            ),
            child: Scaffold(
              bottomNavigationBar: AppBottomNav(
                currentIndex: 0,
                onTap: (_) {},
                items: items,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final pillBox = tester.renderObject<RenderBox>(
        find.descendant(
          of: find.byType(AppBottomNav),
          matching: find.byType(DecoratedBox),
        ).first,
      );
      expect(pillBox.size.height, lessThanOrEqualTo(66.0));
    });
  });
}
