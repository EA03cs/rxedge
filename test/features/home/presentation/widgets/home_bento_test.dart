import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rxedge/app/l10n/l10n.dart';
import 'package:rxedge/app/theme/theme.dart';
import 'package:rxedge/features/home/presentation/widgets/home_bento.dart';

void main() {
  Widget harness({bool quizzes = true, bool objection = true}) {
    return ProviderScope(
      child: MaterialApp(
        theme: RxTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: HomeBento(showQuizzes: quizzes, showObjection: objection),
          ),
        ),
      ),
    );
  }

  testWidgets('Quick start has three actions without repeating For you', (
    tester,
  ) async {
    await tester.pumpWidget(harness());
    expect(find.text('Product guide'), findsOneWidget);
    expect(find.text('Quick quiz'), findsOneWidget);
    expect(find.text('Doctor Objection'), findsOneWidget);
    expect(find.byType(InkWell), findsNWidgets(3));
    expect(find.text('Continue Learning'), findsNothing);
    expect(find.text('Latest Challenge'), findsNothing);
  });

  testWidgets('hidden sections leave the guide at full width', (tester) async {
    await tester.pumpWidget(harness(quizzes: false, objection: false));
    expect(find.text('Product guide'), findsOneWidget);
    expect(find.byType(InkWell), findsOneWidget);
    expect(find.byType(VerticalDivider), findsNothing);
  });

  testWidgets('actions fit a narrow phone with large type', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(harness());
    expect(tester.takeException(), isNull);
  });
}
