import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rxedge/core/utils/result.dart';
import 'package:rxedge/features/auth/domain/entities/user_entity.dart';
import 'package:rxedge/features/auth/presentation/controllers/auth_controller.dart';
import 'package:rxedge/features/home/data/repositories/home_repository_impl.dart';
import 'package:rxedge/features/home/domain/entities/home_dashboard_entity.dart';
import 'package:rxedge/features/home/domain/repositories/home_repository.dart';
import 'package:rxedge/features/home/presentation/screens/home_screen.dart';

import '../../../../support/render_harness.dart';

class MockHomeRepository extends Mock implements HomeRepository {}

class FakeAuthController extends AuthController {
final AuthState _initialState;
FakeAuthController(this._initialState);

@override
AuthState build() => _initialState;
}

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
  stats: const RepStatsEntity(
    points: 350,
    streakDays: 7,
    quizzesCompleted: 18,
  ),
);

void main() {
  testWidgets('HomeScreen dark render at 390', (WidgetTester tester) async {
    final mockRepository = MockHomeRepository();
    when(() => mockRepository.getHomeDashboard(forceRefresh: any(named: 'forceRefresh')))
        .thenAnswer((_) async => Result.success(testDashboard));
    await loadRenderFonts();
    await renderAt(
      tester,
      renderApp(
        const HomeScreen(),
        dark: true,
        overrides: [
          homeRepositoryProvider.overrideWithValue(mockRepository),
          authControllerProvider.overrideWith(
              () => FakeAuthController(const AuthAuthenticated(user: testUser))),
        ],
      ),
      name: 'home_dark',
      width: 390,
      height: 1400,
    );
  });

  testWidgets('HomeScreen light render at 390 (regression)', (WidgetTester tester) async {
    final mockRepository = MockHomeRepository();
    when(() => mockRepository.getHomeDashboard(forceRefresh: any(named: 'forceRefresh')))
        .thenAnswer((_) async => Result.success(testDashboard));
    await loadRenderFonts();
    await renderAt(
      tester,
      renderApp(
        const HomeScreen(),
        overrides: [
          homeRepositoryProvider.overrideWithValue(mockRepository),
          authControllerProvider.overrideWith(
              () => FakeAuthController(const AuthAuthenticated(user: testUser))),
        ],
      ),
      name: 'home_light',
      width: 390,
      height: 1400,
    );
  });
}
