import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rxedge/app/l10n/l10n.dart';
import 'package:rxedge/app/theme/theme.dart';
import 'package:rxedge/features/home/domain/entities/home_dashboard_entity.dart';
import 'package:rxedge/features/home/presentation/widgets/home_bento.dart';

void main() {
  const lesson = ContinueLearningEntity(
    id: 'les_1',
    productName: 'AtorvaCare 20mg',
    lessonTitle: 'Managing SAMS',
    progress: 0.5,
    totalModules: 4,
    completedModules: 2,
  );

  const challenge = MonthlyChallengeEntity(
    id: 'chal_1',
    title: 'Cardiovascular Knowledge Blitz',
    daysLeft: 4,
    progress: 0.72,
    currentRank: 3,
    totalParticipants: 28,
  );

  final updates = [
    HomeUpdateEntity(
      kind: HomeUpdateKind.material,
      id: 'mat_1',
      title: 'Renal safety sub-study',
      occurredAt: DateTime(2026, 12, 17),
    ),
    HomeUpdateEntity(
      kind: HomeUpdateKind.announcement,
      id: 'ban_1',
      title: 'New detailing deck',
      occurredAt: DateTime(2026, 12, 16),
    ),
  ];

  Widget harness({
    List<HomeUpdateEntity> latestUpdates = const [],
    List<UpcomingQuizEntity> quizzes = const [],
    MonthlyChallengeEntity challengeValue = challenge,
  }) {
    return ProviderScope(
      child: MaterialApp(
        theme: RxTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: HomeBento(
              lesson: lesson,
              recommendedProduct: null,
              challenge: challengeValue,
              latestUpdates: latestUpdates,
              quizzes: quizzes,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('Quick Start carries the continue tile and the two dynamic '
      'shortcuts, and no Library or Challenges tile', (tester) async {
    await tester.pumpWidget(harness(latestUpdates: updates));
    await tester.pump();

    expect(find.text('AtorvaCare 20mg'), findsOneWidget);
    expect(find.text('Latest updates'), findsOneWidget);
    expect(find.text('Renal safety sub-study'), findsOneWidget);
    expect(find.text('+1 more'), findsOneWidget);

    expect(find.text('Latest challenges'), findsOneWidget);
    expect(find.text('Cardiovascular Knowledge Blitz'), findsOneWidget);
    expect(find.text('4 days left'), findsOneWidget);

    // The bottom navigation owns these two; Quick Start no longer repeats them.
    expect(find.text('Library'), findsNothing);
    expect(find.text('Challenges'), findsNothing);
  });

  testWidgets('a shortcut with nothing to show disappears instead of leaving a '
      'hole', (tester) async {
    await tester.pumpWidget(harness());
    await tester.pump();

    expect(find.text('Latest updates'), findsNothing);
    expect(find.text('Latest challenges'), findsOneWidget);
  });

  testWidgets('with no dynamic content the continue tile takes the row',
      (tester) async {
    const noChallenge = MonthlyChallengeEntity(
      id: '',
      title: '',
      daysLeft: 0,
      progress: 0,
      currentRank: 0,
      totalParticipants: 0,
    );
    await tester.pumpWidget(harness(challengeValue: noChallenge));
    await tester.pump();

    expect(find.text('AtorvaCare 20mg'), findsOneWidget);
    expect(find.text('Latest updates'), findsNothing);
    expect(find.text('Latest challenges'), findsNothing);
  });
}
