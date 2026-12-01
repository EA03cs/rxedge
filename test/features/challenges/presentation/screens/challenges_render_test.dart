import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rxedge/core/utils/result.dart';
import 'package:rxedge/features/challenges/data/repositories/challenges_repository_impl.dart';
import 'package:rxedge/features/challenges/domain/entities/challenges_entities.dart';
import 'package:rxedge/features/challenges/domain/repositories/challenges_repository.dart';
import 'package:rxedge/features/challenges/presentation/controllers/eye_know_hero_provider.dart';
import 'package:rxedge/features/challenges/presentation/screens/challenges_screen.dart';

import '../../../../support/render_harness.dart';

class MockChallengesRepository extends Mock implements ChallengesRepository {}


  final sampleChallenge = MonthlyChallengeEntity(
    id: 'ch_test',
    title: 'Cardiovascular Blitz: Q4 Master',
    deadline: DateTime.now().add(const Duration(days: 4, hours: 10)),
    rules: const [
      'Complete all 3 core clinical quick quizzes with >= 80% passing score.',
      'Review monthly physician objection and formulate clinical talking points.',
      'Top 3 district performers receive District Spotlight recognition.',
    ],
    currentProgress: 0.72,
    completedMilestones: 5,
    totalMilestones: 7,
    userRank: 3,
    totalParticipants: 34,
    rewards: const ['Spotlight Badge', '+500 Marks'],
    leaderboard: const [
      LeaderboardEntry(
        rank: 1,
        repName: 'Sarah Jenkins',
        territory: 'North District',
        points: 1420,
      ),
      LeaderboardEntry(
        rank: 2,
        repName: 'Ahmed Mansour',
        territory: 'East District',
        points: 1380,
      ),
      LeaderboardEntry(
        rank: 3,
        repName: 'Alex Mercer',
        territory: 'Central District',
        points: 1250,
        isCurrentUser: true,
      ),
    ],
  );

  final sampleQuizzes = [
    QuickQuizEntity(
      startDate: DateTime.now().subtract(const Duration(hours: 9)),
      endDate: DateTime.now().add(const Duration(days: 2, hours: 14)),
      completionWindowDays: 3,
      passingScore: 70,
      questionCount: 10,
      id: 'quiz_1',
      title: 'Cardura XL ABPM Study',
      category: 'Hypertension',
      durationMinutes: 3,
      rewardPoints: 50,
      questions: [
        QuizQuestionEntity(
          id: 'q1',
          question: 'What is GITS advantage?',
          options: ['Option A', 'Option B'],
          correctOptionIndex: 0,
          explanation: 'Smooth 24h plateau.',
        ),
      ],
    ),
  ];

  const sampleObjection = ObjectionOfTheMonthEntity(
    id: 'obj_1',
    doctorQuote: 'Why switch patients from Amlodipine to Cardura XL?',
    doctorName: 'Dr. Tarek El-Khouly',
    doctorSpecialty: 'Consultant Cardiologist',
    productConcerned: 'Cardura XL',
    recommendedResponse: 'Highlight continuous 24h control without peripheral edema.',
    talkingPoints: ['Acknowledge efficacy', 'Contrast edema rates'],
    studyReference: 'ASCOT-BPLA Trial Sub-analysis',
    helpfulCount: 48,
  );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  const tag = String.fromEnvironment('RX_TAG', defaultValue: 'challenges');

  final sampleChallenge = MonthlyChallengeEntity(
    id: 'ch_test',
    title: 'Cardiovascular Blitz: Q4 Master',
    deadline: DateTime.now().add(const Duration(days: 4, hours: 10)),
    rules: const [
      'Complete all 3 core clinical quick quizzes with >= 80% passing score.',
      'Review monthly physician objection and formulate clinical talking points.',
      'Top 3 district performers receive District Spotlight recognition.',
    ],
    currentProgress: 0.72,
    completedMilestones: 5,
    totalMilestones: 7,
    userRank: 3,
    totalParticipants: 34,
    rewards: const ['Spotlight Badge', '+500 Marks'],
    leaderboard: const [
      LeaderboardEntry(
        rank: 1,
        repName: 'Sarah Jenkins',
        territory: 'North District',
        points: 1420,
      ),
      LeaderboardEntry(
        rank: 2,
        repName: 'Ahmed Mansour',
        territory: 'East District',
        points: 1380,
      ),
      LeaderboardEntry(
        rank: 3,
        repName: 'Alex Mercer',
        territory: 'Central District',
        points: 1250,
        isCurrentUser: true,
      ),
    ],
  );

  final sampleQuizzes = [
    QuickQuizEntity(
      startDate: DateTime.now().subtract(const Duration(hours: 9)),
      endDate: DateTime.now().add(const Duration(days: 2, hours: 14)),
      completionWindowDays: 3,
      passingScore: 70,
      questionCount: 10,
      id: 'quiz_1',
      title: 'Cardura XL ABPM Study',
      category: 'Hypertension',
      durationMinutes: 3,
      rewardPoints: 50,
      questions: [
        QuizQuestionEntity(
          id: 'q1',
          question: 'What is GITS advantage?',
          options: ['Option A', 'Option B'],
          correctOptionIndex: 0,
          explanation: 'Smooth 24h plateau.',
        ),
      ],
    ),
  ];

  const sampleObjection = ObjectionOfTheMonthEntity(
    id: 'obj_1',
    doctorQuote: 'Why switch patients from Amlodipine to Cardura XL?',
    doctorName: 'Dr. Tarek El-Khouly',
    doctorSpecialty: 'Consultant Cardiologist',
    productConcerned: 'Cardura XL',
    recommendedResponse: 'Highlight continuous 24h control without peripheral edema.',
    talkingPoints: ['Acknowledge efficacy', 'Contrast edema rates'],
    studyReference: 'ASCOT-BPLA Trial Sub-analysis',
    helpfulCount: 48,
  );

  for (final w in [390.0, 360.0]) {
    for (final tab in [0, 1, 2]) {
      testWidgets('challenges tab $tab at ${w.toInt()}', (tester) async {
        await loadRenderFonts();
        final mockRepo = MockChallengesRepository();
        when(() => mockRepo.getMonthlyChallenge(forceRefresh: any(named: 'forceRefresh')))
            .thenAnswer((_) async => Result.success(sampleChallenge));
        when(() => mockRepo.getQuickQuizzes(forceRefresh: any(named: 'forceRefresh')))
            .thenAnswer((_) async => Result.success(sampleQuizzes));
        when(() => mockRepo.getObjectionOfTheMonth(forceRefresh: any(named: 'forceRefresh')))
            .thenAnswer((_) async => const Result.success(sampleObjection));
        await renderAt(
          tester,
          renderApp(
            ChallengesScreen(initialTabIndex: tab),
            overrides: [
              challengesRepositoryProvider.overrideWithValue(mockRepo),
              eyeKnowStatsProvider.overrideWith(
                (ref) async => const EyeKnowStats(
                  creditsEarned: 120,
                  achievements: 1,
                  submissions: [
                    QuizSubmission(title: 'October quiz', percentage: 90, passed: true),
                    QuizSubmission(title: 'September quiz', percentage: 70, passed: true),
                  ],
                ),
              ),
            ],
          ),
          name: '${tag}_tab$tab',
          width: w,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }
}
