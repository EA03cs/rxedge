import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rxedge/app/l10n/l10n.dart';
import 'package:rxedge/core/error/failures.dart';
import 'package:rxedge/core/utils/result.dart';
import 'package:rxedge/core/widgets/widgets.dart';
import 'package:rxedge/features/challenges/data/repositories/challenges_repository_impl.dart';
import 'package:rxedge/features/challenges/domain/entities/challenges_entities.dart';
import 'package:rxedge/features/challenges/domain/repositories/challenges_repository.dart';
import 'package:rxedge/features/challenges/presentation/screens/quick_quiz_screen.dart';
import 'package:rxedge/features/home/domain/entities/home_dashboard_entity.dart';
import 'package:rxedge/features/home/presentation/controllers/home_controller.dart';
import 'package:rxedge/features/profile/domain/entities/profile_entities.dart';
import 'package:rxedge/features/profile/presentation/controllers/profile_controller.dart';

class MockChallengesRepository extends Mock implements ChallengesRepository {}

class FakeHomeController extends HomeController {
  @override
  Future<HomeDashboardEntity> build() async {
    throw UnimplementedError();
  }

  @override
  Future<void> refresh() async {}
}

class FakeProfileController extends ProfileController {
  @override
  Future<UserProfileEntity> build() async {
    throw UnimplementedError();
  }

  @override
  Future<void> refresh() async {}
}

void main() {
  late MockChallengesRepository mockRepo;

  const sampleQuiz = QuickQuizEntity(
    id: 'quiz_test',
    title: 'Cardura XL Clinical Recall',
    category: 'Hypertension',
    durationMinutes: 2,
    rewardPoints: 50,
    questions: [
      QuizQuestionEntity(
        id: 'q1',
        question: 'What is the primary GITS pharmacokinetic advantage?',
        options: [
          'High 2-hour peak plasma spikes',
          'Consistent 24-hour plasma plateau with zero spikes',
        ],
        correctOptionIndex: 1,
        explanation: 'GITS osmotic pump ensures constant zero-order delivery.',
      ),
      QuizQuestionEntity(
        id: 'q2',
        question: 'What is the standard starting dose?',
        options: [
          '4mg once daily taken with breakfast',
          '16mg divided twice daily',
        ],
        correctOptionIndex: 0,
        explanation: 'Standard starting dose is 4mg once daily with food.',
      ),
    ],
  );

  const perfectServerResult = QuizSubmissionResultEntity(
    attemptId: 'att_server_perfect',
    scorePercentage: 100,
    isPassed: true,
    passingScore: 70,
    pointsAwarded: 50,
    answers: [
      QuizAnswerEvaluationEntity(
        questionId: 'q1',
        questionText: 'What is the primary GITS pharmacokinetic advantage?',
        selectedOptionText: 'Consistent 24-hour plasma plateau with zero spikes',
        correctOptionText: 'Consistent 24-hour plasma plateau with zero spikes',
        isCorrect: true,
        explanation: 'GITS osmotic pump ensures constant zero-order delivery.',
      ),
      QuizAnswerEvaluationEntity(
        questionId: 'q2',
        questionText: 'What is the standard starting dose?',
        selectedOptionText: '4mg once daily taken with breakfast',
        correctOptionText: '4mg once daily taken with breakfast',
        isCorrect: true,
        explanation: 'Standard starting dose is 4mg once daily with food.',
      ),
    ],
  );

  setUp(() {
    mockRepo = MockChallengesRepository();
    when(() => mockRepo.submitQuizAnswers(
          quizId: any(named: 'quizId'),
          answers: any(named: 'answers'),
        )).thenAnswer((_) async => const Result.success(perfectServerResult));
    when(() => mockRepo.getMonthlyChallenge(forceRefresh: any(named: 'forceRefresh')))
        .thenAnswer((_) async => const Result.failure(ServerFailure(debugMessage: 'test')));
    when(() => mockRepo.getQuickQuizzes(forceRefresh: any(named: 'forceRefresh')))
        .thenAnswer((_) async => const Result.success([]));
    when(() => mockRepo.getObjectionOfTheMonth(forceRefresh: any(named: 'forceRefresh')))
        .thenAnswer((_) async => const Result.failure(ServerFailure(debugMessage: 'test')));
  });

  Widget buildTestWidget() {
    return ProviderScope(
      overrides: [
        challengesRepositoryProvider.overrideWithValue(mockRepo),
        homeControllerProvider.overrideWith(FakeHomeController.new),
        profileControllerProvider.overrideWith(FakeProfileController.new),
      ],
      child: const MaterialApp(
        themeMode: ThemeMode.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: QuickQuizScreen(quiz: sampleQuiz),
      ),
    );
  }

  group('QuickQuizScreen Widget Tests', () {
    testWidgets('executes interactive quiz flow with immediate feedback and result screen',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildTestWidget());
      await tester.pump();

      // Question 1
      expect(find.byType(ProgressBar), findsOneWidget);
      expect(find.text('What is the primary GITS pharmacokinetic advantage?'), findsOneWidget);
      expect(find.text('Consistent 24-hour plasma plateau with zero spikes'), findsOneWidget);

      // Select Option B (Correct)
      await tester.tap(find.text('Consistent 24-hour plasma plateau with zero spikes'));
      await tester.pumpAndSettle();

      // Immediate feedback appears
      expect(find.text('Correct Recall'), findsOneWidget);
      expect(find.text('GITS osmotic pump ensures constant zero-order delivery.'), findsOneWidget);
      expect(find.text('Next'), findsOneWidget);

      // Tap Next
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      // Question 2
      expect(find.text('What is the standard starting dose?'), findsOneWidget);

      // Select Option A (Correct)
      await tester.tap(find.text('4mg once daily taken with breakfast'));
      await tester.pumpAndSettle();

      expect(find.text('Finish'), findsOneWidget);

      // Tap Finish
      await tester.tap(find.text('Finish'));
      await tester.pumpAndSettle();

      // Result screen (values strictly from server result)
      expect(find.text('100%'), findsOneWidget);
      expect(find.text('You passed!'), findsOneWidget);
      expect(find.text('2 of 2 right \u00b7 your score is saved'), findsOneWidget);
      expect(find.text('+50 credits'), findsOneWidget); // Server pointsAwarded, not local formula
      expect(find.text('Pass mark 70%'), findsOneWidget);
      expect(find.text('YOUR ANSWERS'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
      expect(find.text('Back to dashboard'), findsOneWidget);

      // No mistakes: review button opens the review screen on All
      await tester.tap(find.text('Review answers'));
      await tester.pumpAndSettle();
      expect(find.text('Review answers'), findsOneWidget);
      expect(find.text('Incorrect (0)'), findsOneWidget);
      expect(find.text('Correct (2)'), findsOneWidget);
      expect(find.text('All 2'), findsOneWidget);
      expect(find.text('Correct answer'), findsNWidgets(2));

      await tester.tap(find.text('Incorrect (0)'));
      await tester.pumpAndSettle();
      expect(find.text('Flawless! Zero incorrect answers to review.'), findsOneWidget);
    });

    testWidgets('shows incorrect answer breakdown with dual indicators and filters dynamically',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      when(() => mockRepo.submitQuizAnswers(
            quizId: any(named: 'quizId'),
            answers: any(named: 'answers'),
          )).thenAnswer(
        (_) async => const Result.success(
          QuizSubmissionResultEntity(
            attemptId: 'att_server_partial',
            scorePercentage: 50,
            isPassed: false,
            passingScore: 70,
            pointsAwarded: 0,
            answers: [
              QuizAnswerEvaluationEntity(
                questionId: 'q1',
                questionText: 'What is the primary GITS pharmacokinetic advantage?',
                selectedOptionText: 'Consistent 24-hour plasma plateau with zero spikes',
                correctOptionText: 'Consistent 24-hour plasma plateau with zero spikes',
                isCorrect: true,
                explanation: 'GITS osmotic pump ensures constant zero-order delivery.',
              ),
              QuizAnswerEvaluationEntity(
                questionId: 'q2',
                questionText: 'What is the standard starting dose?',
                selectedOptionText: '16mg divided twice daily',
                correctOptionText: '4mg once daily taken with breakfast',
                isCorrect: false,
                explanation: 'Standard starting dose is 4mg once daily with food.',
              ),
            ],
          ),
        ),
      );

      await tester.pumpWidget(buildTestWidget());
      await tester.pump();

      // Q1: Select Option B (Correct)
      await tester.tap(find.text('Consistent 24-hour plasma plateau with zero spikes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      // Q2: Select Option B (Incorrect: correct is 4mg)
      await tester.tap(find.text('16mg divided twice daily'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Finish'));
      await tester.pumpAndSettle();

      // Result screen
      expect(find.text('1 of 2 right \u00b7 your score is saved'), findsOneWidget);
      expect(find.text('+0 credits'), findsOneWidget);
      expect(find.text('YOUR ANSWERS'), findsOneWidget);

      // Review incorrect answers
      await tester.tap(find.text('Review incorrect answers'));
      await tester.pumpAndSettle();
      expect(find.text('Incorrect (1)'), findsOneWidget);
      expect(find.text('Correct (1)'), findsOneWidget);
      expect(find.text('All 2'), findsOneWidget);
      expect(find.textContaining('What is the standard starting dose?'), findsOneWidget);
      expect(find.textContaining('What is the primary GITS'), findsNothing);
      expect(find.text('Your answer'), findsOneWidget);
      expect(find.text('16mg divided twice daily'), findsOneWidget);
      expect(find.text('Correct answer'), findsOneWidget);
      expect(find.text('4mg once daily taken with breakfast'), findsOneWidget);

      await tester.tap(find.text('All 2'));
      await tester.pumpAndSettle();
      expect(find.textContaining('What is the primary GITS'), findsOneWidget);
      expect(find.textContaining('What is the standard starting dose?'), findsOneWidget);

      await tester.tap(find.text('Correct (1)'));
      await tester.pumpAndSettle();
      expect(find.textContaining('What is the primary GITS'), findsOneWidget);
      expect(find.textContaining('What is the standard starting dose?'), findsNothing);
    });

    testWidgets('renders English breakdown with dual indicators and correct labels',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(ProviderScope(
        overrides: [
          challengesRepositoryProvider.overrideWithValue(mockRepo),
          homeControllerProvider.overrideWith(FakeHomeController.new),
          profileControllerProvider.overrideWith(FakeProfileController.new),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: QuickQuizScreen(quiz: sampleQuiz),
        ),
      ));
      await tester.pumpAndSettle();

      // Answer Q1
      await tester.tap(find.text('Consistent 24-hour plasma plateau with zero spikes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      // Answer Q2
      await tester.tap(find.text('4mg once daily taken with breakfast'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Finish'));
      await tester.pumpAndSettle();

      // Verify result summary and review
      expect(find.text('YOUR ANSWERS'), findsOneWidget);
      await tester.tap(find.text('Review answers'));
      await tester.pumpAndSettle();
      expect(find.text('Incorrect (0)'), findsOneWidget);
      expect(find.text('Correct (2)'), findsOneWidget);
      expect(find.text('Correct answer'), findsNWidgets(2));
    });

    testWidgets('opens completed attempt review directly in breakdown mode',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      const minimalQuiz = QuickQuizEntity(
        id: 'quiz-done',
        title: 'Rohto Dry Aid Review Quiz',
        category: 'Ophthalmology',
        durationMinutes: 3,
        rewardPoints: 50,
        isCompleted: true,
        questions: [],
      );

      const reviewResult = QuizSubmissionResultEntity(
        attemptId: 'att-done',
        scorePercentage: 50,
        isPassed: false,
        passingScore: 70,
        pointsAwarded: 0,
        answers: [
          QuizAnswerEvaluationEntity(
            questionId: 'q1',
            questionText: 'How long does Rohto Dry Aid relieve dryness?',
            selectedOptionId: 'o1',
            selectedOptionText: 'Up to 12 hours',
            correctOptionId: 'o1',
            correctOptionText: 'Up to 12 hours',
            isCorrect: true,
            explanation: 'Lasts up to 12 hours.',
          ),
          QuizAnswerEvaluationEntity(
            questionId: 'q2',
            questionText: 'How long can Rohto Dry Aid be kept after opening?',
            selectedOptionId: 'o3',
            selectedOptionText: '1 month',
            correctOptionId: 'o4',
            correctOptionText: '3 months',
            isCorrect: false,
            explanation: 'Discard 3 months after first opening.',
          ),
        ],
      );

      await tester.pumpWidget(const ProviderScope(
        child: MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: [Locale('en')],
          home: QuickQuizScreen(
            quiz: minimalQuiz,
            initialReviewResult: reviewResult,
          ),
        ),
      ));
      await tester.pumpAndSettle();

      // Completed attempts open straight on the review screen
      expect(find.text('Review answers'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
      expect(find.text('Incorrect (1)'), findsOneWidget);
      expect(find.text('Correct (1)'), findsOneWidget);
      expect(find.text('All 2'), findsOneWidget);
      expect(find.textContaining('How long does Rohto Dry Aid relieve dryness?'), findsNothing);
      expect(find.textContaining('How long can Rohto Dry Aid be kept after opening?'), findsOneWidget);

      await tester.tap(find.text('All 2'));
      await tester.pumpAndSettle();
      expect(find.textContaining('How long does Rohto Dry Aid relieve dryness?'), findsOneWidget);
      expect(find.textContaining('How long can Rohto Dry Aid be kept after opening?'), findsOneWidget);
    });

    testWidgets(
        'auto-opens completed attempt review when quiz.isCompleted is true',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      const completedQuiz = QuickQuizEntity(
        id: 'quiz-already-done',
        title: 'Rohto Dry Aid Attempted Quiz',
        category: 'Ophthalmology',
        durationMinutes: 3,
        rewardPoints: 50,
        isCompleted: true,
        questions: [],
      );

      const reviewResult = QuizSubmissionResultEntity(
        attemptId: 'att-prev',
        scorePercentage: 100,
        isPassed: true,
        passingScore: 70,
        pointsAwarded: 50,
        answers: [
          QuizAnswerEvaluationEntity(
            questionId: 'q1',
            questionText: 'What technology powers Rohto Dry Aid?',
            selectedOptionId: 'o1',
            selectedOptionText: 'Tearshield Technology',
            correctOptionId: 'o1',
            correctOptionText: 'Tearshield Technology',
            isCorrect: true,
            explanation: 'Works on all layers of the tear film.',
          ),
        ],
      );

      when(() => mockRepo.getQuizAttemptReview('quiz-already-done'))
          .thenAnswer((_) async => const Result.success(reviewResult));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            challengesRepositoryProvider.overrideWithValue(mockRepo),
            homeControllerProvider.overrideWith(FakeHomeController.new),
            profileControllerProvider.overrideWith(FakeProfileController.new),
          ],
          child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: [Locale('en')],
            home: QuickQuizScreen(quiz: completedQuiz),
          ),
        ),
      );
      await tester.pumpAndSettle();

      verify(() => mockRepo.getQuizAttemptReview('quiz-already-done')).called(1);
      expect(find.text('Review answers'), findsOneWidget);
      expect(find.textContaining('one attempt, no retakes'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
      expect(find.textContaining('What technology powers Rohto Dry Aid?'), findsOneWidget);
    });

    testWidgets(
        'recovers gracefully on 409 single-attempt conflict by showing saved review',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      const serverQuiz = QuickQuizEntity(
        id: 'quiz-409',
        title: 'Rohto Cool Clinical Quiz',
        category: 'Ophthalmology',
        durationMinutes: 3,
        rewardPoints: 40,
        isCompleted: false,
        questions: [
          QuizQuestionEntity(
            id: 'q1',
            question: 'Which patients benefit from Rohto Cool?',
            options: ['Contact lens wearers & screen fatigue', 'None'],
            optionIds: ['opt1', 'opt2'],
            correctOptionIndex: -1,
            explanation: '',
          ),
        ],
      );

      const reviewResult = QuizSubmissionResultEntity(
        attemptId: 'att-409',
        scorePercentage: 100,
        isPassed: true,
        passingScore: 70,
        pointsAwarded: 40,
        answers: [
          QuizAnswerEvaluationEntity(
            questionId: 'q1',
            questionText: 'Which patients benefit from Rohto Cool?',
            selectedOptionId: 'opt1',
            selectedOptionText: 'Contact lens wearers & screen fatigue',
            correctOptionId: 'opt1',
            correctOptionText: 'Contact lens wearers & screen fatigue',
            isCorrect: true,
            explanation: 'Refreshes tired eyes and supports lens comfort.',
          ),
        ],
      );

      when(() => mockRepo.submitQuizAnswers(
            quizId: 'quiz-409',
            answers: any(named: 'answers'),
          )).thenAnswer(
        (_) async => const Result.failure(
          ServerFailure(
            statusCode: 409,
            debugMessage: 'You have already completed your single attempt for this quiz',
          ),
        ),
      );
      when(() => mockRepo.getQuizAttemptReview('quiz-409'))
          .thenAnswer((_) async => const Result.success(reviewResult));
      when(() => mockRepo.getQuickQuizzes(forceRefresh: any(named: 'forceRefresh')))
          .thenAnswer((_) async => const Result.success([]));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            challengesRepositoryProvider.overrideWithValue(mockRepo),
            homeControllerProvider.overrideWith(FakeHomeController.new),
            profileControllerProvider.overrideWith(FakeProfileController.new),
          ],
          child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: [Locale('en')],
            home: QuickQuizScreen(quiz: serverQuiz),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Contact lens wearers & screen fatigue'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Finish'));
      await tester.pumpAndSettle();

      expect(find.text('Review answers'), findsOneWidget);
            expect(
        find.text(
          'You have already attempted this quiz. Retakes are not permitted per challenge policy.',
        ),
        findsOneWidget,
      );
    });

    testWidgets(
        'shows error with Retry on network/5xx submit failure without marking completed, and recovers on retry',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      const serverQuiz = QuickQuizEntity(
        id: 'quiz-retry',
        title: 'Rohto Dry Aid Clinical Quiz',
        category: 'Ophthalmology',
        durationMinutes: 3,
        rewardPoints: 50,
        isCompleted: false,
        questions: [
          QuizQuestionEntity(
            id: 'q1',
            question: 'How long does Rohto Dry Aid relieve dryness?',
            options: ['Up to 12 hours', 'Up to 1 hour'],
            optionIds: ['opt1', 'opt2'],
            correctOptionIndex: -1,
            explanation: '',
          ),
        ],
      );

      const successResult = QuizSubmissionResultEntity(
        attemptId: 'att-retry-ok',
        scorePercentage: 100,
        isPassed: true,
        passingScore: 70,
        pointsAwarded: 50,
        answers: [
          QuizAnswerEvaluationEntity(
            questionId: 'q1',
            questionText: 'How long does Rohto Dry Aid relieve dryness?',
            selectedOptionId: 'opt1',
            selectedOptionText: 'Up to 12 hours',
            correctOptionId: 'opt1',
            correctOptionText: 'Up to 12 hours',
            isCorrect: true,
            explanation: 'Tearshield Technology lasts up to 12 hours.',
          ),
        ],
      );

      var attempts = 0;
      when(() => mockRepo.submitQuizAnswers(
            quizId: 'quiz-retry',
            answers: any(named: 'answers'),
          )).thenAnswer((_) async {
        attempts++;
        if (attempts == 1) {
          return const Result.failure(
            ServerFailure(statusCode: 500, debugMessage: 'Internal Server Error'),
          );
        }
        if (attempts == 2) {
          return const Result.failure(
            NetworkFailure(debugMessage: 'SocketException'),
          );
        }
        return const Result.success(successResult);
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            challengesRepositoryProvider.overrideWithValue(mockRepo),
            homeControllerProvider.overrideWith(FakeHomeController.new),
            profileControllerProvider.overrideWith(FakeProfileController.new),
          ],
          child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: [Locale('en')],
            home: QuickQuizScreen(quiz: serverQuiz),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Up to 12 hours'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Finish'));
      await tester.pumpAndSettle();

      // First failure (500): error with Retry is shown, quiz NOT marked completed
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.text('YOUR ANSWERS'), findsNothing);
      expect(find.text('+50 credits'), findsNothing);

      // Tap Retry -> second failure (NetworkFailure): still shows ErrorState + Retry
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.text('YOUR ANSWERS'), findsNothing);

      // Tap Retry -> third attempt succeeds: renders server-evaluated result screen
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.byType(ErrorState), findsNothing);
      expect(find.text('YOUR ANSWERS'), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);
      expect(find.text('1 of 1 right \u00b7 your score is saved'), findsOneWidget);
      expect(find.text('+50 credits'), findsOneWidget);
            verify(() => mockRepo.submitQuizAnswers(
            quizId: 'quiz-retry',
            answers: any(named: 'answers'),
          )).called(3);
    });
  });
}
