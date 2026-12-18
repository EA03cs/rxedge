import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rxedge/core/utils/result.dart';
import 'package:rxedge/features/auth/domain/entities/user_entity.dart';
import 'package:rxedge/features/auth/presentation/controllers/auth_controller.dart';
import 'package:rxedge/features/home/data/repositories/home_repository_impl.dart';
import 'package:rxedge/features/home/domain/entities/home_dashboard_entity.dart';
import 'package:rxedge/features/home/domain/repositories/home_repository.dart';
import 'package:rxedge/features/home/presentation/screens/home_screen.dart';
import 'package:rxedge/features/learn/domain/entities/learning_entities.dart';
import 'package:rxedge/features/learn/presentation/controllers/learn_controller.dart';

import '../../../../support/render_harness.dart';
import '../../../../support/rohto_seed_data.dart';

class MockHomeRepository extends Mock implements HomeRepository {}

class FakeAuthController extends AuthController {
  final AuthState _initialState;
  FakeAuthController(this._initialState);

  @override
  AuthState build() => _initialState;
}

class SeededLearnController extends LearnController {
  @override
  Future<List<ProductLearningEntity>> build() async =>
      RohtoSeedData.products.map((p) => p.toDomain()).toList();
}

const _user = UserEntity(
  id: 'usr_01',
  email: 'rep@rxedge.com',
  employeeId: 'MR-4402',
  displayName: 'Alex Morgan',
  role: 'Senior Medical Representative',
  territory: 'Cardio-Metabolic North',
  token: 'jwt_mock_token',
);

final _lesson = ContinueLearningEntity(
  id: 'les_rda_1',
  productName: 'Rohto Dry Aid',
  lessonTitle: 'Tearshield Technology & 3-Layer Tear Film Support',
  progress: 0.5,
  totalModules: 4,
  completedModules: 2,
  estimatedMinutes: 6,
  pointsReward: 50,
  source: ContinueLearningSource.lastOpened,
  imageUrl: null,
);

final _material = ContinueLearningEntity(
  id: 'mat_42',
  productName: 'Rohto Dry Aid',
  lessonTitle: 'Dry Eye Detailing Brochure',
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

final _banners = <HomeBannerEntity>[
  const HomeBannerEntity(
    imageUrl: 'https://cdn.example.com/banner-1.png',
    title: 'Focus on Rohto Dry Aid',
    subtitle: 'New tear-film evidence for your next call',
    buttonLabel: 'Open product',
    placement: 'carousel',
    targetType: 'product',
    targetId: 'prod-rohto-dry-aid',
  ),
  const HomeBannerEntity(
    imageUrl: 'https://cdn.example.com/banner-2.png',
    title: 'Everything for your next visit',
    buttonLabel: 'Browse library',
    placement: 'carousel',
    targetRoute: '/library',
  ),
];

final _updates = <HomeUpdateEntity>[
  HomeUpdateEntity(
    kind: HomeUpdateKind.material,
    id: 'mat_9',
    title: 'Rohto Dry Aid Phase IV Tear-Film Sub-study',
    productName: 'Rohto Dry Aid',
    isNewEdition: true,
    version: 2,
    occurredAt: DateTime(2026, 12, 17),
    fileUrl: 'https://cdn.example.com/mat_9.pdf',
    mimeType: 'application/pdf',
  ),
  HomeUpdateEntity(
    kind: HomeUpdateKind.material,
    id: 'mat_10',
    title: 'Prescribing checklist — winter dry-eye season',
    productName: 'Rohto Dry Aid',
    occurredAt: DateTime(2026, 12, 15),
    fileUrl: 'https://cdn.example.com/mat_10.pdf',
    mimeType: 'application/pdf',
  ),
  HomeUpdateEntity(
    kind: HomeUpdateKind.announcement,
    id: 'ban_9',
    title: 'New detailing deck is live',
    subtitle: 'Updated for Q1 kick-off',
    targetType: 'product',
    targetId: 'prod-rohto-dry-aid',
    occurredAt: DateTime(2026, 12, 14),
  ),
];

final _quizzes = <UpcomingQuizEntity>[
  UpcomingQuizEntity(
    id: 'quiz_1',
    title: 'Dry-eye differential recall sprint',
    status: QuizAvailability.open,
    questionsCount: 5,
    challengeMarksReward: 25,
    endDate: DateTime(2026, 12, 24),
    productName: 'Rohto Dry Aid',
  ),
  UpcomingQuizEntity(
    id: 'quiz_2',
    title: 'Preservative safety refresher',
    status: QuizAvailability.upcoming,
    startDate: DateTime(2026, 12, 28),
    questionsCount: 4,
    challengeMarksReward: 15,
  ),
];

HomeDashboardEntity _dashboard({
  ContinueLearningEntity? resume,
  bool withBanners = true,
  bool withUpdates = true,
  bool withChallenges = true,
}) =>
    HomeDashboardEntity(
      continueLesson: resume,
      continueLearning: resume,
      recommendedProduct: const RecommendedProductEntity(
        id: 'prod-rohto-dry-aid',
        productName: 'Rohto Dry Aid',
        therapeuticArea: 'Ophthalmology (Dry Eye)',
        description: 'Tearshield restoration.',
      ),
      challenge: const MonthlyChallengeEntity(
        id: 'chal_dec',
        title: 'Dry Eye Knowledge Blitz',
        daysLeft: 6,
        progress: 0.72,
        currentRank: 3,
        totalParticipants: 28,
      ),
      objection: const DoctorObjectionEntity(
        id: 'obj_1',
        doctorQuote: '“My patients say the drops sting at first.”',
        doctorName: 'Dr. Hana Farouk',
        specialty: 'Consultant Ophthalmologist',
        productConcerned: 'Rohto Dry Aid',
        responseSummary: 'Explain the pH-balanced formulation.',
      ),
      recentMaterials: const [],
      latestUpdates: withUpdates ? _updates : const [],
      upcomingQuizzes: withChallenges ? _quizzes : const [],
      upcomingChallenge: withChallenges
          ? UpcomingChallengeEntity(
              id: 'chal_jan',
              title: 'January Field Sprint',
              startDate: DateTime(2027, 1, 1),
            )
          : null,
      stats: const RepStatsEntity(
        points: 350,
        streakDays: 7,
        quizzesCompleted: 18,
        completedLessons: 4,
        totalLessons: 10,
      ),
      banners: withBanners ? _banners : const [],
    );

void main() {
  setUpAll(() {
    registerFallbackValue(HomeBannerEntity(imageUrl: ''));
  });

  Future<void> render(
    WidgetTester tester, {
    required String name,
    required HomeDashboardEntity dashboard,
    bool dark = false,
    bool rtl = false,
    double height = 1500,
  }) async {
    final repo = MockHomeRepository();
    when(() => repo.recordLessonOpen(any())).thenAnswer((_) async {});
    when(() => repo.recordMaterialOpen(any())).thenAnswer((_) async {});
    when(() => repo.getHomeDashboard(forceRefresh: any(named: 'forceRefresh')))
        .thenAnswer((_) async => Result.success(dashboard));

    await loadRenderFonts();
    final child = rtl
        ? Directionality(
            textDirection: TextDirection.rtl,
            child: const HomeScreen(),
          )
        : const HomeScreen();

    await renderAt(
      tester,
      renderApp(
        child,
        dark: dark,
        overrides: [
          homeRepositoryProvider.overrideWithValue(repo),
          authControllerProvider.overrideWith(
            () => FakeAuthController(const AuthAuthenticated(user: _user)),
          ),
          learnControllerProvider.overrideWith(SeededLearnController.new),
        ],
      ),
      name: name,
      width: 390,
      height: height,
    );
    expect(tester.takeException(), isNull);
  }

  testWidgets('Home v2 light: resume, updates, challenges, spotlight',
      (tester) async {
    await render(
      tester,
      name: 'home_v2_light',
      dashboard: _dashboard(resume: _lesson),
    );
  });

  testWidgets('Home v2 dark', (tester) async {
    await render(
      tester,
      name: 'home_v2_dark',
      dashboard: _dashboard(resume: _lesson),
      dark: true,
    );
  });

  testWidgets('Home v2 with a material as the resume item', (tester) async {
    await render(
      tester,
      name: 'home_v2_material',
      dashboard: _dashboard(resume: _material, withBanners: false),
    );
  });

  testWidgets('Home v2 right to left', (tester) async {
    await render(
      tester,
      name: 'home_v2_rtl',
      dashboard: _dashboard(resume: _lesson),
      rtl: true,
    );
  });

  testWidgets('Home v2 with no updates, challenges or banners', (tester) async {
    await render(
      tester,
      name: 'home_v2_sparse',
      dashboard: _dashboard(
        resume: _lesson,
        withBanners: false,
        withUpdates: false,
        withChallenges: false,
      ),
      height: 900,
    );
  });
}
