import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:rxedge/features/challenges/domain/entities/challenges_entities.dart';
import 'package:rxedge/features/challenges/presentation/screens/quick_quiz_screen.dart';

import '../../../../support/render_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  const tag = String.fromEnvironment('RX_TAG', defaultValue: 'quiz');

  const quiz = QuickQuizEntity(
    id: 'quiz_r',
    title: 'Rohto Dry Aid',
    category: 'Dry eye',
    durationMinutes: 3,
    rewardPoints: 20,
    passingScore: 70,
    questions: [
      QuizQuestionEntity(
        id: 'q1',
        question: 'What makes Tearshield\u2122 different from most lubricating drops?',
        options: [
          'It works on one layer of the tear film',
          'It works on all layers to mimic a stable, natural tear',
          'It only cools the eye',
          'It replaces any other drop',
        ],
        correctOptionIndex: -1,
        explanation: 'Tearshield supports all layers of the tear film.',
      ),
      QuizQuestionEntity(
        id: 'q2',
        question: 'Menthol in Dry Aid?',
        options: ['Option A', 'Option B', 'Option C', 'Option D'],
        correctOptionIndex: -1,
        explanation: '',
      ),
      QuizQuestionEntity(
        id: 'q3',
        question: 'What makes Tearshield different?',
        options: ['Option A', 'Option B', 'Option C', 'Option D'],
        correctOptionIndex: -1,
        explanation: '',
      ),
      QuizQuestionEntity(
        id: 'q4',
        question: 'Shelf life after opening?',
        options: ['Option A', 'Option B', 'Option C', 'Option D'],
        correctOptionIndex: -1,
        explanation: '',
      ),
      QuizQuestionEntity(
        id: 'q5',
        question: 'Pack size?',
        options: ['Option A', 'Option B', 'Option C', 'Option D'],
        correctOptionIndex: -1,
        explanation: '',
      ),
      QuizQuestionEntity(
        id: 'q6',
        question: 'Active ingredient?',
        options: ['Option A', 'Option B', 'Option C', 'Option D'],
        correctOptionIndex: -1,
        explanation: '',
      ),
      QuizQuestionEntity(
        id: 'q7',
        question: 'Opening time?',
        options: ['Option A', 'Option B', 'Option C', 'Option D'],
        correctOptionIndex: -1,
        explanation: '',
      ),
      QuizQuestionEntity(
        id: 'q8',
        question: 'Preservatives?',
        options: ['Option A', 'Option B', 'Option C', 'Option D'],
        correctOptionIndex: -1,
        explanation: '',
      ),
      QuizQuestionEntity(
        id: 'q9',
        question: 'Pregnancy use?',
        options: ['Option A', 'Option B', 'Option C', 'Option D'],
        correctOptionIndex: -1,
        explanation: '',
      ),
      QuizQuestionEntity(
        id: 'q10',
        question: 'Stinging?',
        options: ['Option A', 'Option B', 'Option C', 'Option D'],
        correctOptionIndex: -1,
        explanation: '',
      ),
    ],
  );

  const result = QuizSubmissionResultEntity(
    attemptId: 'a1',
    scorePercentage: 80,
    isPassed: true,
    passingScore: 70,
    pointsAwarded: 20,
    answers: [
      QuizAnswerEvaluationEntity(
        questionId: 'q1',
        questionText: 'What makes Tearshield\u2122 different from most lubricating drops?',
        selectedOptionText: 'It works on one layer of the tear film',
        correctOptionText: 'It works on all layers to mimic a stable, natural tear',
        isCorrect: false,
      ),
      QuizAnswerEvaluationEntity(
        questionId: 'q2',
        questionText: 'Menthol in Dry Aid?',
        selectedOptionText: 'Option A',
        correctOptionText: 'Option A',
        isCorrect: true,
      ),
      QuizAnswerEvaluationEntity(
        questionId: 'q3',
        questionText: 'What makes Tearshield different?',
        selectedOptionText: 'Option A',
        correctOptionText: 'Option A',
        isCorrect: true,
      ),
      QuizAnswerEvaluationEntity(
        questionId: 'q4',
        questionText: 'Shelf life after opening?',
        selectedOptionText: 'Option A',
        correctOptionText: 'Option A',
        isCorrect: true,
      ),
      QuizAnswerEvaluationEntity(
        questionId: 'q5',
        questionText: 'Pack size?',
        selectedOptionText: 'Option A',
        correctOptionText: 'Option A',
        isCorrect: true,
      ),
      QuizAnswerEvaluationEntity(
        questionId: 'q6',
        questionText: 'Active ingredient?',
        selectedOptionText: 'Option A',
        correctOptionText: 'Option A',
        isCorrect: true,
      ),
      QuizAnswerEvaluationEntity(
        questionId: 'q7',
        questionText: 'Opening time?',
        selectedOptionText: '6 months',
        correctOptionText: '3 months after its very first opening',
        isCorrect: false,
      ),
      QuizAnswerEvaluationEntity(
        questionId: 'q8',
        questionText: 'Preservatives?',
        selectedOptionText: 'Option A',
        correctOptionText: 'Option A',
        isCorrect: true,
      ),
      QuizAnswerEvaluationEntity(
        questionId: 'q9',
        questionText: 'Pregnancy use?',
        selectedOptionText: 'Option A',
        correctOptionText: 'Option A',
        isCorrect: true,
      ),
      QuizAnswerEvaluationEntity(
        questionId: 'q10',
        questionText: 'Stinging?',
        selectedOptionText: 'Option A',
        correctOptionText: 'Option A',
        isCorrect: true,
      ),
    ],
  );

  setUpAll(loadRenderFonts);

  for (final w in [390.0, 320.0]) {
    testWidgets('question $w', (tester) async {
      await renderAt(tester, renderApp(const QuickQuizScreen(quiz: quiz)),
          name: '${tag}_question', width: w);
    });
    testWidgets('question selected $w', (tester) async {
      await renderAt(
        tester,
        renderApp(const QuickQuizScreen(quiz: quiz)),
        name: '${tag}_question_selected',
        width: w,
        beforeCapture: (t) async {
          await t.tap(find.text('It works on all layers to mimic a stable, natural tear'));
          await t.pump(const Duration(milliseconds: 200));
        },
      );
    });
    testWidgets('review $w', (tester) async {
      await renderAt(
          tester,
          renderApp(const QuickQuizScreen(
              quiz: quiz, initialReviewResult: result)),
          name: '${tag}_review', width: w);
    });
    testWidgets('result $w', (tester) async {
      await renderAt(
          tester,
          renderApp(const QuickQuizScreen(
              quiz: quiz, initialReviewResult: result, showSummaryFirst: true)),
          name: '${tag}_result', width: w);
    });
  }
}
