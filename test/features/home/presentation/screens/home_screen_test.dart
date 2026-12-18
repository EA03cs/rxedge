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
import 'package:rxedge/features/learn/domain/entities/learning_entities.dart';
import 'package:rxedge/features/learn/presentation/controllers/learn_controller.dart';
import 'package:rxedge/features/learn/presentation/screens/learn_screen.dart';
import 'package:rxedge/features/learn/presentation/screens/lesson_screen.dart';
import 'package:rxedge/features/learn/presentation/screens/product_learning_screen.dart';
import 'package:rxedge/features/library/presentation/screens/library_screen.dart';
import 'package:rxedge/features/library/presentation/screens/pdf_viewer_screen.dart';

import '../../../../support/rohto_seed_data.dart';

class MockHomeRepository extends Mock implements HomeRepository {}

class FakeAuthController extends AuthController {
  final AuthState _initialState;
  FakeAuthController(this._initialState);

  @override
  AuthState build() => _initialState;
}

class EmptyLearnController extends LearnController {
  @override
  Future<List<ProductLearningEntity>> build() async =>
      const <ProductLearningEntity>[];
}

class SeededLearnController extends LearnController {
  @override
  Future<List<ProductLearningEntity>> build() async =>
      RohtoSeedData.products.map((p) => p.toDomain()).toList();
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

  final continueLesson = const ContinueLearningEntity(
    id: 'les_cardio_204',
    productName: 'AtorvaCare 20mg',
    lessonTitle: 'Managing Statin-Associated Muscle Symptoms (SAMS)',
    progress: 0.5,
    totalModules: 4,
    completedModules: 2,
    estimatedMinutes: 6,
    type: ContinueLearningType.lesson,
    source: ContinueLearningSource.lastOpened,
    pointsReward: 50,
  );

  final latestUpdates = <HomeUpdateEntity>[
    HomeUpdateEntity(
      kind: HomeUpdateKind.material,
      id: 'mat_9',
      title: 'AtorvaCare Phase IV Renal Safety Sub-study',
      productName: 'AtorvaCare 20mg',
      isNewEdition: true,
      version: 2,
      occurredAt: DateTime(2026, 12, 17),
      fileUrl: 'https://cdn.example.com/mat_9.pdf',
      mimeType: 'application/pdf',
    ),
    HomeUpdateEntity(
      kind: HomeUpdateKind.announcement,
      id: 'ban_2',
      title: 'New detailing deck is live',
      subtitle: 'Updated for Q1',
      targetType: 'product',
      targetId: 'prod-rohto-dry-aid',
      occurredAt: DateTime(2026, 12, 16),
    ),
  ];

  final quizzes = <UpcomingQuizEntity>[
    UpcomingQuizEntity(
      id: 'quiz_1',
      title: 'Cardio recall sprint',
      status: QuizAvailability.open,
      questionsCount: 5,
      challengeMarksReward: 25,
      endDate: DateTime(2026, 12, 24),
      productName: 'Cardura XL',
    ),
    UpcomingQuizEntity(
      id: 'quiz_2',
      title: 'Renal safety refresher',
      status: QuizAvailability.upcoming,
      startDate: DateTime(2026, 12, 28),
      questionsCount: 4,
      challengeMarksReward: 15,
    ),
  ];

  HomeDashboardEntity buildDashboard({
    ContinueLearningEntity? resume,
    List<HomeUpdateEntity>? updates,
    List<UpcomingQuizEntity>? quizList,
    UpcomingChallengeEntity? upcoming,
    bool includeUpcoming = true,
    List<HomeBannerEntity>? banners,
    RecommendedProductEntity? recommended,
    bool includeRecommended = true,
  }) {
    return HomeDashboardEntity(
      continueLesson: resume,
      continueLearning: resume,
      recommendedProduct: includeRecommended
          ? (recommended ??
              const RecommendedProductEntity(
                id: 'prod_cardura_xl',
                productName: 'Cardura XL',
                therapeuticArea: 'Hypertension & BPH',
                description: 'GITS sustained blood pressure control.',
              ))
          : null,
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
      recentMaterials: const [],
      latestUpdates: updates ?? latestUpdates,
      upcomingQuizzes: quizList ?? quizzes,
      upcomingChallenge: includeUpcoming
          ? (upcoming ??
              UpcomingChallengeEntity(
                id: 'chal_jan',
                title: 'January Field Sprint',
                startDate: DateTime(2027, 1, 1),
              ))
          : null,
      stats: const RepStatsEntity(
        points: 350,
        streakDays: 7,
        quizzesCompleted: 18,
      ),
      banners: banners ?? const [],
    );
  }

  setUpAll(() {
    registerFallbackValue(HomeBannerEntity(imageUrl: ''));
  });

  setUp(() {
    mockRepository = MockHomeRepository();
    when(() => mockRepository.recordLessonOpen(any())).thenAnswer((_) async {});
    when(() => mockRepository.recordMaterialOpen(any())).thenAnswer((_) async {});
  });

  Widget buildTestableScreen({
    required Widget child,
    AuthState authState = const AuthAuthenticated(user: testUser),
    LearnController Function()? learn,
  }) {
    return ProviderScope(
      overrides: [
        homeRepositoryProvider.overrideWithValue(mockRepository),
        authControllerProvider.overrideWith(() => FakeAuthController(authState)),
        learnControllerProvider.overrideWith(learn ?? EmptyLearnController.new),
      ],
      child: MaterialApp(
        theme: RxTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: child,
      ),
    );
  }

  Future<void> pumpHome(
    WidgetTester tester, {
    required HomeDashboardEntity dashboard,
    LearnController Function()? learn,
  }) async {
    when(
      () => mockRepository.getHomeDashboard(
        forceRefresh: any(named: 'forceRefresh'),
      ),
    ).thenAnswer((_) async => Result.success(dashboard));

    tester.view.physicalSize = const Size(1200, 3600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      buildTestableScreen(child: const HomeScreen(), learn: learn),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
  }

  group('HomeScreen layout', () {
    testWidgets('renders the new Home order and no duplicated tab shortcuts',
        (tester) async {
      await pumpHome(tester, dashboard: buildDashboard(resume: continueLesson));

      // Header + search
      expect(find.textContaining('Alex'), findsWidgets);
      expect(find.text('AM'), findsOneWidget);
      expect(find.byIcon(LucideIcons.bell), findsOneWidget);
      expect(find.text('Search drug monographs, guidelines...'), findsOneWidget);

      // Continue learning, full width, labelled as the last opened item
      expect(find.text('Continue from where you left off'), findsOneWidget);
      expect(find.text('AtorvaCare 20mg'), findsWidgets);
      expect(
        find.text('Managing Statin-Associated Muscle Symptoms (SAMS)'),
        findsOneWidget,
      );
      expect(find.text('Continue'), findsOneWidget);
      expect(find.text('2/4'), findsOneWidget);
      expect(find.text('6 min'), findsOneWidget);

      // Latest updates
      expect(find.text('Latest updates'), findsOneWidget);
      expect(
        find.text('AtorvaCare Phase IV Renal Safety Sub-study'),
        findsOneWidget,
      );
      expect(find.text('New detailing deck is live'), findsOneWidget);
      expect(find.text('New edition'), findsOneWidget);
      expect(find.text('Announcement'), findsOneWidget);

      // Latest challenges
      expect(find.text('Latest challenges'), findsOneWidget);
      expect(find.text('January Field Sprint'), findsOneWidget);
      expect(find.text('Cardio recall sprint'), findsOneWidget);
      expect(find.text('Renal safety refresher'), findsOneWidget);
      expect(find.text('Open now'), findsOneWidget);

      // Product spotlight + objection
      expect(find.text('Product spotlight'), findsOneWidget);
      expect(find.text('Cardura XL'), findsWidgets);
      expect(find.text('Explore'), findsOneWidget);
      expect(find.text('Objection of the Month'), findsOneWidget);
      expect(find.text('“Why switch patients to Cardura XL?”'), findsOneWidget);

      // The duplicated shortcuts are gone: no Quick start bento, no tools row,
      // no "For you" carousel, and no Library/Challenges tile on Home.
      expect(find.text('Quick start', findRichText: true), findsNothing);
      expect(find.text('Quick start'), findsNothing);
      expect(find.text('Visual Aid'), findsNothing);
      expect(find.text('Quick Quiz'), findsNothing);
      expect(find.text('Log Voice'), findsNothing);
      expect(find.text('For you', findRichText: true), findsNothing);
      expect(find.text('Library'), findsNothing);
      expect(find.text('Challenges'), findsNothing);

      // No filled primary AppButton on Home: cards are the tap targets.
      final primary = tester
          .widgetList<AppButton>(find.byType(AppButton))
          .where((b) => b.variant == AppButtonVariant.primary);
      expect(primary, isEmpty);
    });

    testWidgets('shows the next uncompleted lesson labelled "Next up"',
        (tester) async {
      final fallback = ContinueLearningEntity(
        id: 'les_next',
        productName: 'Rohto Dry Aid',
        lessonTitle: 'Tearshield Technology',
        progress: 0.25,
        totalModules: 4,
        completedModules: 1,
        source: ContinueLearningSource.nextIncomplete,
      );
      await pumpHome(tester, dashboard: buildDashboard(resume: fallback));

      expect(find.text('Next up'), findsOneWidget);
      expect(find.text('Continue from where you left off'), findsNothing);
      expect(find.text('Tearshield Technology'), findsOneWidget);
    });

    testWidgets('renders a material continue item with Open and New edition',
        (tester) async {
      final material = ContinueLearningEntity(
        id: 'mat_42',
        productName: 'AtorvaCare 20mg',
        lessonTitle: 'Renal safety brochure',
        progress: 0,
        totalModules: 0,
        completedModules: 0,
        type: ContinueLearningType.material,
        source: ContinueLearningSource.lastOpened,
        materialType: 'brochure',
        mimeType: 'application/pdf',
        version: 2,
        isNewEdition: true,
        fileUrl: 'https://cdn.example.com/mat_42.pdf',
      );
      await pumpHome(tester, dashboard: buildDashboard(resume: material));

      expect(find.text('Renal safety brochure'), findsOneWidget);
      expect(find.text('Open'), findsOneWidget);
      expect(find.text('Brochure'), findsOneWidget);
      expect(find.text('New edition'), findsWidgets);
      expect(find.text('Continue'), findsNothing);
    });

    testWidgets('falls back to the recommended product when there is no activity',
        (tester) async {
      await pumpHome(tester, dashboard: buildDashboard(resume: null));

      expect(find.text('Start with Cardura XL'), findsOneWidget);
      expect(find.text('Start lesson'), findsOneWidget);
    });

    testWidgets('hides latest updates and challenges when the backend sends none',
        (tester) async {
      await pumpHome(
        tester,
        dashboard: buildDashboard(
          resume: continueLesson,
          updates: const [],
          quizList: const [],
          includeUpcoming: false,
          includeRecommended: false,
        ),
      );

      expect(find.text('Latest updates'), findsNothing);
      expect(find.text('Latest challenges'), findsNothing);
      expect(find.text('Product spotlight'), findsNothing);
      // The rest of Home still renders.
      expect(find.text('Continue from where you left off'), findsOneWidget);
      expect(find.text('Objection of the Month'), findsOneWidget);
    });

    testWidgets('renders the skeleton loader while loading', (tester) async {
      final completer = Completer<Result<HomeDashboardEntity>>();
      when(
        () => mockRepository.getHomeDashboard(
          forceRefresh: any(named: 'forceRefresh'),
        ),
      ).thenAnswer((_) => completer.future);

      await tester.pumpWidget(buildTestableScreen(child: const HomeScreen()));
      await tester.pump();

      expect(find.byType(HomeSkeletonLoader), findsOneWidget);
      expect(find.byType(SkeletonBox), findsWidgets);

      completer.complete(Result.success(buildDashboard(resume: continueLesson)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
    });

    testWidgets('renders ErrorState on failure and retries', (tester) async {
      when(() => mockRepository.getHomeDashboard(forceRefresh: false)).thenAnswer(
        (_) async =>
            const Result.failure(NetworkFailure(debugMessage: 'Connection failed')),
      );
      when(() => mockRepository.getHomeDashboard(forceRefresh: true)).thenAnswer(
        (_) async => Result.success(buildDashboard(resume: continueLesson)),
      );

      await tester.pumpWidget(buildTestableScreen(child: const HomeScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Continue from where you left off'), findsOneWidget);
    });
  });

  group('Home actions', () {
    testWidgets('tapping the continue card records one lesson open and opens the lesson',
        (tester) async {
      final seededLesson = ContinueLearningEntity(
        id: 'les_rda_1',
        productName: 'Rohto Dry Aid',
        lessonTitle: 'Tearshield Technology & 3-Layer Tear Film Support',
        progress: 0.5,
        totalModules: 2,
        completedModules: 1,
        source: ContinueLearningSource.lastOpened,
      );
      await pumpHome(
        tester,
        dashboard: buildDashboard(resume: seededLesson),
        learn: SeededLearnController.new,
      );

      await tester.tap(find.text('Continue'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));

      verify(() => mockRepository.recordLessonOpen('les_rda_1')).called(1);
      verifyNever(() => mockRepository.recordMaterialOpen(any()));
      expect(find.byType(LessonScreen), findsOneWidget);
    });

    testWidgets('with no catalogue the continue card still records and opens the learn tab',
        (tester) async {
      await pumpHome(tester, dashboard: buildDashboard(resume: continueLesson));

      await tester.tap(find.text('Continue'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      verify(() => mockRepository.recordLessonOpen('les_cardio_204')).called(1);
      expect(find.byType(LearnScreen), findsOneWidget);
    });

    testWidgets('tapping a material continue card records one material open and opens the file',
        (tester) async {
      final material = ContinueLearningEntity(
        id: 'mat_42',
        productName: 'AtorvaCare 20mg',
        lessonTitle: 'Renal safety brochure',
        progress: 0,
        totalModules: 0,
        completedModules: 0,
        type: ContinueLearningType.material,
        source: ContinueLearningSource.lastOpened,
        fileUrl: 'https://cdn.example.com/mat_42.pdf',
        mimeType: 'application/pdf',
      );
      await pumpHome(tester, dashboard: buildDashboard(resume: material));

      await tester.tap(find.text('Open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      verify(() => mockRepository.recordMaterialOpen('mat_42')).called(1);
      verifyNever(() => mockRepository.recordLessonOpen(any()));
      expect(find.byType(PdfViewerScreen), findsOneWidget);
    });

    testWidgets('tapping a material update records one open and opens the viewer',
        (tester) async {
      await pumpHome(tester, dashboard: buildDashboard(resume: continueLesson));

      await tester.tap(
        find.text('AtorvaCare Phase IV Renal Safety Sub-study'),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      verify(() => mockRepository.recordMaterialOpen('mat_9')).called(1);
      verifyNever(() => mockRepository.recordLessonOpen(any()));
      expect(find.byType(PdfViewerScreen), findsOneWidget);
    });

    testWidgets('an announcement opens its product target', (tester) async {
      await pumpHome(
        tester,
        dashboard: buildDashboard(resume: continueLesson),
        learn: SeededLearnController.new,
      );

      await tester.tap(find.text('New detailing deck is live'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(ProductLearningScreen), findsOneWidget);
    });

    testWidgets('a banner with a typed product target opens that product',
        (tester) async {
      await pumpHome(
        tester,
        dashboard: buildDashboard(
          resume: continueLesson,
          banners: const [
            HomeBannerEntity(
              imageUrl: 'https://cdn.example.com/banner.png',
              title: 'Focus on Rohto Dry Aid',
              buttonLabel: 'Open',
              placement: 'carousel',
              targetType: 'product',
              targetId: 'prod-rohto-dry-aid',
            ),
          ],
        ),
        learn: SeededLearnController.new,
      );

      await tester.tap(find.text('Focus on Rohto Dry Aid'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(ProductLearningScreen), findsOneWidget);
    });

    testWidgets('a legacy banner that only carries a route still opens that route',
        (tester) async {
      await pumpHome(
        tester,
        dashboard: buildDashboard(
          resume: continueLesson,
          banners: const [
            HomeBannerEntity(
              imageUrl: 'https://cdn.example.com/legacy.png',
              title: 'Browse the library',
              placement: 'carousel',
              targetRoute: '/library',
            ),
          ],
        ),
      );

      await tester.tap(find.text('Browse the library'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(LibraryScreen), findsOneWidget);
    });
  });
}
