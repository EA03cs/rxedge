import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rxedge/app/l10n/l10n.dart';
import 'package:rxedge/app/theme/theme.dart';
import 'package:rxedge/core/error/failures.dart';
import 'package:rxedge/core/utils/result.dart';
import 'package:rxedge/core/widgets/widgets.dart';
import 'package:rxedge/features/auth/domain/entities/user_entity.dart';
import 'package:rxedge/features/auth/presentation/controllers/auth_controller.dart';
import 'package:rxedge/features/home/data/repositories/home_repository_impl.dart';
import 'package:rxedge/features/home/domain/entities/home_dashboard_entity.dart';
import 'package:rxedge/features/home/domain/repositories/home_repository.dart';
import 'package:rxedge/features/home/presentation/screens/home_screen.dart';
import 'package:rxedge/features/home/presentation/widgets/home_skeleton_loader.dart';

class MockHomeRepository extends Mock implements HomeRepository {}

class FakeAuthController extends AuthController {
  final AuthState _initialState;
  FakeAuthController(this._initialState);

  @override
  AuthState build() => _initialState;
}

void main() {
  late MockHomeRepository mockRepository;

  const testUser = UserEntity(
    id: 'usr_01',
    email: 'alex.morgan@novapharma.internal',
    employeeId: 'MR-4402',
    displayName: 'Alex Morgan',
    role: 'Senior Medical Representative',
    territory: 'Cardio-Metabolic North',
    token: 'jwt_mock_token',
  );

  final testDashboard = HomeDashboardEntity(
    continueLesson: const ContinueLearningEntity(
      id: 'les_cardio_204',
      productName: 'AtorvaCare 20mg',
      lessonTitle: 'Managing Statin-Associated Muscle Symptoms (SAMS)',
      progress: 0.65,
      totalModules: 4,
      completedModules: 2,
    ),
    recommendedProduct: const RecommendedProductEntity(
      id: 'prod_cardura_xl',
      productName: 'Cardura XL',
      therapeuticArea: 'Hypertension & BPH',
      description: 'GITS sustained blood pressure control.',
    ),
    challenge: const MonthlyChallengeEntity(
      id: 'chal_nov_q4',
      title: 'Cardiovascular Knowledge Blitz',
      daysLeft: 4,
      progress: 0.72,
      currentRank: 3,
      totalParticipants: 28,
    ),
    objection: const DoctorObjectionEntity(
      id: 'obj_vance_01',
      doctorQuote: '“Why switch patients to Cardura XL?”',
      doctorName: 'Dr. Robert Vance',
      specialty: 'Consultant Cardiologist',
      productConcerned: 'Cardura XL',
      responseSummary: 'Highlight 24h plasma concentration stability.',
    ),
    recentMaterials: [
      MaterialUpdateEntity(
        id: 'mat_01',
        title: 'AtorvaCare Phase IV Renal Safety Sub-study',
        specialty: 'Cardiology',
        badgeType: MaterialBadgeType.newRelease,
        updatedAt: DateTime(2026, 11, 8),
      ),
      MaterialUpdateEntity(
        id: 'mat_02',
        title: 'Cardura XL 2026 Dosing & Titration Monograph',
        specialty: 'Internal Medicine',
        badgeType: MaterialBadgeType.updated,
        updatedAt: DateTime(2026, 11, 6),
      ),
    ],
    latestUpdates: [
      HomeUpdateEntity(
        kind: HomeUpdateKind.material,
        id: 'mat_01',
        title: 'AtorvaCare Phase IV Renal Safety Sub-study',
        isNewEdition: true,
        occurredAt: DateTime(2026, 12, 17),
      ),
      HomeUpdateEntity(
        kind: HomeUpdateKind.announcement,
        id: 'ban_2',
        title: 'New detailing deck is live',
        occurredAt: DateTime(2026, 12, 16),
      ),
    ],
    upcomingQuizzes: [
      UpcomingQuizEntity(
        id: 'quiz_1',
        title: 'Cardio recall sprint',
        status: QuizAvailability.open,
        endDate: DateTime(2026, 12, 24),
        questionsCount: 5,
      ),
    ],
    stats: const RepStatsEntity(
      points: 350,
      streakDays: 7,
      quizzesCompleted: 18,
    ),
  );

  setUp(() {
    mockRepository = MockHomeRepository();
  });

  Widget buildTestableScreen({
    required Widget child,
    AuthState authState = const AuthAuthenticated(user: testUser),
  }) {
    return ProviderScope(
      overrides: [
        homeRepositoryProvider.overrideWithValue(mockRepository),
        authControllerProvider.overrideWith(() => FakeAuthController(authState)),
      ],
      child: MaterialApp(
        theme: RxTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: child,
      ),
    );
  }

  group('HomeScreen Widget Tests', () {
    testWidgets('renders all 8 sections and enforces single filled primary button rule',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      when(() => mockRepository.getHomeDashboard(forceRefresh: any(named: 'forceRefresh')))
          .thenAnswer((_) async => Result.success(testDashboard));

      await tester.pumpWidget(buildTestableScreen(child: const HomeScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // 1. Header (Greeting + Name, Avatar, Bell)
      expect(find.textContaining('Alex'), findsWidgets);
      expect(find.text('AM'), findsOneWidget); // User initials in avatar
      expect(find.byIcon(LucideIcons.bell), findsOneWidget);

      // 2. Search bar
      expect(find.text('Search drug monographs, guidelines...'), findsOneWidget);

      // 3. Continue learning card
      expect(find.text('AtorvaCare 20mg'), findsOneWidget);
      expect(
        find.text('Managing Statin-Associated Muscle Symptoms (SAMS)'),
        findsOneWidget,
      );
      expect(find.text('Continue'), findsOneWidget);
      expect(find.text('Quick start', findRichText: true), findsOneWidget);
      // Quick Start no longer repeats the bottom navigation: Library and
      // Challenges have no tile here any more.
      expect(find.text('Library'), findsNothing);
      expect(find.text('Challenges'), findsNothing);
      // The dynamic shortcuts take their place, with real content.
      expect(find.text('Latest updates'), findsWidgets);
      expect(find.text('Latest challenges'), findsWidgets);
      // Header stat chips come from RepStats.
      expect(find.textContaining('lessons'), findsOneWidget);
      expect(find.textContaining('quiz'), findsOneWidget);
      expect(find.textContaining('-day streak'), findsOneWidget);

      // 4. This month's challenge
      expect(find.text('Cardiovascular Knowledge Blitz'), findsOneWidget);
      expect(find.text('4 days left'), findsOneWidget);

      // 5. Objection of the month
      expect(find.text('Objection of the Month'), findsOneWidget);
      expect(find.text('“Why switch patients to Cardura XL?”'), findsOneWidget);
      expect(find.text('See how to respond'), findsOneWidget);

      // 6. Core portfolio modules 2x2 grid is removed in Phase 2
      expect(find.text('Core Portfolio Modules'), findsNothing);

      // 7. For you section
      expect(find.text('For you', findRichText: true), findsOneWidget);
      // The tools row is gone: Home carries content, not duplicated shortcuts.
      expect(find.text('Log Voice'), findsNothing);
      expect(find.text('Visual Aid'), findsNothing);
      expect(find.text('Quick Quiz'), findsNothing);
      // The same material shows in the Quick Start shortcut, the Latest
      // updates row and the For you card: one item, three real places.
      expect(find.text('AtorvaCare Phase IV Renal Safety Sub-study'), findsWidgets);
      expect(find.text('Cardura XL 2026 Dosing & Titration Monograph'), findsOneWidget);
      expect(find.text('New'), findsOneWidget);
      expect(find.text('Updated'), findsWidgets);

      // 8. Stats moved to Profile in Home v3
      expect(find.text('Challenge Marks'), findsNothing);
      expect(find.text('Day Streak'), findsNothing);

      // No filled AppButton on Home: tiles are tappable cards.
      final primary = tester
          .widgetList<AppButton>(find.byType(AppButton))
          .where((b) => b.variant == AppButtonVariant.primary);
      expect(primary, isEmpty);
    });

    testWidgets('renders new user empty state with recommended product when no lesson started',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final emptyLessonDashboard = HomeDashboardEntity(
        continueLesson: null,
        recommendedProduct: const RecommendedProductEntity(
          id: 'prod_rohto_dry_aid',
          productName: 'Rohto Dry Aid',
          therapeuticArea: 'Ophthalmology (Dry Eye)',
          description: 'Tearshield restoration.',
        ),
        challenge: testDashboard.challenge,
        objection: testDashboard.objection,
        recentMaterials: testDashboard.recentMaterials,
        stats: testDashboard.stats,
      );

      when(() => mockRepository.getHomeDashboard(forceRefresh: any(named: 'forceRefresh')))
          .thenAnswer((_) async => Result.success(emptyLessonDashboard));

      await tester.pumpWidget(buildTestableScreen(child: const HomeScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // Verifies empty state copy
      expect(find.text('Start with Rohto Dry Aid'), findsOneWidget);
      expect(find.text('Start lesson'), findsOneWidget);

      // Home has no filled primary AppButton (tiles are tappable cards)
      expect(
        tester
            .widgetList<AppButton>(find.byType(AppButton))
            .where((btn) => btn.variant == AppButtonVariant.primary),
        isEmpty,
      );
    });

    testWidgets('renders skeleton loader when dashboard is loading',
        (WidgetTester tester) async {
      final completer = Completer<Result<HomeDashboardEntity>>();
      when(() => mockRepository.getHomeDashboard(forceRefresh: any(named: 'forceRefresh')))
          .thenAnswer((_) => completer.future);

      await tester.pumpWidget(buildTestableScreen(child: const HomeScreen()));
      await tester.pump(); // Start building while completer is pending

      expect(find.byType(HomeSkeletonLoader), findsOneWidget);
      expect(find.byType(SkeletonBox), findsWidgets);

      // Complete to avoid any pending futures
      completer.complete(Result.success(testDashboard));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
    });

    testWidgets('renders ErrorState on failure and handles retry',
        (WidgetTester tester) async {
      // Home now asks the server on every load, so the failure and the retry
      // are two calls to the same method: fail first, succeed on retry.
      var calls = 0;
      when(() => mockRepository.getHomeDashboard(forceRefresh: true))
          .thenAnswer((_) async {
        calls++;
        if (calls == 1) {
          return const Result<HomeDashboardEntity>.failure(
            NetworkFailure(debugMessage: 'Connection failed'),
          );
        }
        return Result<HomeDashboardEntity>.success(testDashboard);
      });

      await tester.pumpWidget(buildTestableScreen(child: const HomeScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      // Tap retry
      await tester.tap(find.text('Retry'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // Successfully resolved after retry
      expect(find.text('AtorvaCare 20mg'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);
    });

    testWidgets('hides empty challenge, objection, and recommended product sections',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      const allEmptyDashboard = HomeDashboardEntity(
        continueLesson: null,
        recommendedProduct: null,
        challenge: MonthlyChallengeEntity(
          id: '',
          title: '',
          daysLeft: 0,
          progress: 0.0,
          currentRank: 0,
          totalParticipants: 0,
        ),
        objection: DoctorObjectionEntity(
          id: '',
          doctorQuote: '',
          doctorName: '',
          specialty: '',
          productConcerned: '',
          responseSummary: '',
        ),
        recentMaterials: [],
        stats: RepStatsEntity(
          points: 0,
          streakDays: 0,
          quizzesCompleted: 0,
        ),
      );

      when(() => mockRepository.getHomeDashboard(forceRefresh: any(named: 'forceRefresh')))
          .thenAnswer((_) async => const Result.success(allEmptyDashboard));

      await tester.pumpWidget(buildTestableScreen(child: const HomeScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Rohto Dry Aid'), findsNothing);
      expect(find.text("This Month's Challenge"), findsNothing);
      expect(find.text('Objection of the Month'), findsNothing);
    });

    testWidgets(
      'wraps Scaffold in RxBackdrop and uses bundled Home photos despite slot banners',
      (tester) async {
        const dashboardWithSlotBanner = HomeDashboardEntity(
          challenge: MonthlyChallengeEntity(
            id: 'ch_1',
            title: 'Spring Mastery',
            daysLeft: 5,
            progress: 0.4,
            currentRank: 3,
            totalParticipants: 20,
          ),
          objection: DoctorObjectionEntity(
            id: 'obj_1',
            doctorQuote: 'Quote',
            doctorName: 'Dr. Ali',
            specialty: 'Ophthalmology',
            productConcerned: 'Rohto Dry Aid',
            responseSummary: 'Response',
          ),
          recentMaterials: [],
          stats: RepStatsEntity(
            points: 120,
            streakDays: 3,
            quizzesCompleted: 2,
          ),
          banners: [
            HomeBannerEntity(
              imageUrl: 'https://example.com/slot-override.jpg',
              placement: 'slot',
            ),
            HomeBannerEntity(
              imageUrl: 'https://example.com/slot-override-2.jpg',
              placement: 'slot',
            ),
          ],
        );

        when(
          () => mockRepository.getHomeDashboard(
            forceRefresh: any(named: 'forceRefresh'),
          ),
        ).thenAnswer((_) async => const Result.success(dashboardWithSlotBanner));

        await tester.pumpWidget(buildTestableScreen(child: const HomeScreen()));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        expect(
          find.descendant(
            of: find.byType(HomeScreen),
            matching: find.byType(RxBackdrop),
          ),
          findsOneWidget,
        );

        bool hasAssetImage(String assetName) =>
            find
                .descendant(
                  of: find.byType(HomeScreen),
                  matching: find.byWidgetPredicate(
                    (w) =>
                        w is Image &&
                        w.image is AssetImage &&
                        (w.image as AssetImage).assetName == assetName,
                  ),
                )
                .evaluate()
                .isNotEmpty;

        expect(hasAssetImage('assets/images/1-home_header.jpg'), isTrue);
        expect(hasAssetImage('assets/images/2-home_continue.jpg'), isTrue);
        // The Library and Challenge tiles left Quick Start, and their bundled
        // photos went with them.
        expect(hasAssetImage('assets/images/3-home_library.jpg'), isFalse);
        expect(hasAssetImage('assets/images/4-home_challenge.jpg'), isFalse);
      },
    );
  });
}
