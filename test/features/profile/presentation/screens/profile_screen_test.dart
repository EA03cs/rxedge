import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rxedge/app/l10n/l10n.dart';
import 'package:rxedge/core/error/failures.dart';
import 'package:rxedge/core/utils/result.dart';
import 'package:rxedge/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:rxedge/features/profile/domain/entities/profile_entities.dart';
import 'package:rxedge/features/profile/domain/repositories/profile_repository.dart';
import 'package:rxedge/features/profile/presentation/controllers/company_ranking_provider.dart';
import 'package:rxedge/features/profile/presentation/screens/profile_screen.dart';

const CompanyRankingEntity _sentinel = CompanyRankingEntity(myRank: -1, totalParticipants: 0, rows: []);

class MockProfileRepository extends Mock implements ProfileRepository {}

void main() {
  late MockProfileRepository mockRepo;

  final sampleProfile = UserProfileEntity(
    id: 'usr_1',
    displayName: 'Alex Mercer',
    email: 'alex@rxedgepharma.com',
    employeeId: 'MR-7842',
    territory: 'Cairo North & Heliopolis',
    role: 'Senior Medical Representative',
    points: 1250,
    streakDays: 4,
    badges: [
      BadgeEntity(
        id: 'b1',
        name: 'Spotlight Rep',
        description: 'Top performer',
        earnedAt: DateTime(2026, 10, 1),
      ),
      BadgeEntity(
        id: 'b2',
        name: 'Cardio Ace',
        description: '100% Cardio quiz pass',
        earnedAt: DateTime(2026, 10, 15),
      ),
    ],
    notificationPreferences: const NotificationPreferencesEntity(),
    storageUsageBytes: 25800000,
  );

  setUpAll(() {
    registerFallbackValue(const NotificationPreferencesEntity());
  });

  setUp(() {
    mockRepo = MockProfileRepository();
    when(() => mockRepo.getProfile()).thenAnswer((_) async => Result.success(sampleProfile));
    when(() => mockRepo.clearCachedDownloads()).thenAnswer((_) async => const Result.success(null));
  });

  final _defaultRanking = CompanyRankingEntity(
    myRank: 2,
    totalParticipants: 10,
    rows: const [
      RankingEntryEntity(rank: 1, name: 'Sara K.', points: 1300),
      RankingEntryEntity(rank: 2, name: 'Alex Mercer', points: 1250, isMe: true),
    ],
  );

  Widget buildTestWidget({CompanyRankingEntity? ranking = _sentinel}) {
    final resolved = identical(ranking, _sentinel) ? _defaultRanking : ranking;
    return ProviderScope(
      overrides: [
        profileRepositoryProvider.overrideWithValue(mockRepo),
        companyRankingProvider.overrideWith((ref, id) async => resolved),
      ],
      child: const MaterialApp(
        themeMode: ThemeMode.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ProfileScreen(),
      ),
    );
  }

  group('ProfileScreen Widget Tests', () {
    testWidgets('renders rep details, stats, ranking and settings', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('Alex Mercer'), findsOneWidget);
      expect(find.text('Senior Medical Representative'), findsOneWidget);

      // Stats come from the profile and the server ranking.
      expect(find.text('1250'), findsWidgets);
      expect(find.text('Credits'), findsOneWidget);
      expect(find.text('#2'), findsOneWidget);
      expect(find.text('2'), findsWidgets);
      expect(find.text('COMPANY RANKING'), findsOneWidget);
      expect(find.text('Sara K.'), findsOneWidget);
      expect(find.text('You'), findsOneWidget);

      expect(find.text('Notifications'), findsOneWidget);
      expect(find.text('Dark mode'), findsOneWidget);
      expect(find.text('Light'), findsOneWidget);
      expect(find.text('Contact Marketing'), findsOneWidget);
      expect(find.text('Language'), findsNothing);
      expect(find.text('English'), findsNothing);
      // No download/storage UI: PDFs open in-app only.
      expect(find.text('Clear Cached Downloads'), findsNothing);
    });

    testWidgets('hides ranking when the rep is not ranked', (tester) async {
      await tester.pumpWidget(buildTestWidget(ranking: null));
      await tester.pumpAndSettle();
      expect(find.text('COMPANY RANKING'), findsNothing);
      expect(find.text('-'), findsOneWidget);
    });

    testWidgets('logout button prompts confirmation dialog', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Sign Out'));
      await tester.tap(find.text('Sign Out'));
      await tester.pumpAndSettle();

      expect(find.text('Are you sure you want to sign out? You will need your employee credentials to sign back in.'), findsOneWidget);
    });

    testWidgets('notification toggle updates optimistically and persists on success',
        (tester) async {
      final completer = Completer<Result<void>>();
      when(() => mockRepo.updateNotificationPreferences(any()))
          .thenAnswer((_) => completer.future);

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Notifications'));
      await tester.pumpAndSettle();

      final firstSwitch = find.byType(Switch).first;
      await tester.ensureVisible(firstSwitch);
      expect(tester.widget<Switch>(firstSwitch).value, isTrue);

      await tester.tap(firstSwitch);
      await tester.pump();

      // Optimistic state before PATCH finishes
      expect(tester.widget<Switch>(firstSwitch).value, isFalse);

      completer.complete(const Result.success(null));
      await tester.pumpAndSettle();

      expect(tester.widget<Switch>(firstSwitch).value, isFalse);
      expect(find.byType(SnackBar), findsNothing);
      verify(
        () => mockRepo.updateNotificationPreferences(
          const NotificationPreferencesEntity(
            newMaterials: false,
            monthlyChallenges: true,
            feedbackReplies: true,
            quizReminders: true,
          ),
        ),
      ).called(1);
    });

    testWidgets('notification toggle rolls back and shows error SnackBar on PATCH failure',
        (tester) async {
      final completer = Completer<Result<void>>();
      when(() => mockRepo.updateNotificationPreferences(any()))
          .thenAnswer((_) => completer.future);

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Notifications'));
      await tester.pumpAndSettle();

      final firstSwitch = find.byType(Switch).first;
      await tester.ensureVisible(firstSwitch);
      expect(tester.widget<Switch>(firstSwitch).value, isTrue);

      await tester.tap(firstSwitch);
      await tester.pump();

      // Optimistically toggled off while PATCH is in flight
      expect(tester.widget<Switch>(firstSwitch).value, isFalse);

      completer.complete(
        const Result.failure(ServerFailure(statusCode: 500, debugMessage: 'Server error')),
      );
      await tester.pumpAndSettle();

      // Rolled back to original value + friendly error SnackBar shown
      expect(tester.widget<Switch>(firstSwitch).value, isTrue);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(
        find.text('The server encountered an error. Please try again shortly.'),
        findsOneWidget,
      );
    });
  });
}
