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
    questions: [
      QuizQuestionEntity(
        id: 'q1',
        question:
            'What makes Tearshield different from most lubricating drops?',
        options: [
          'It works on one layer of the tear film',
          'It works on all layers to mimic a stable, natural tear',
          'It only cools the eye',
          'It replaces any other drop',
        ],
        correctOptionIndex: -1,
        explanation: 'Tearshield supports all layers of the tear film.',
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
        questionText: 'Tear film layers',
        selectedOptionText: 'It works on one layer of the tear film',
        correctOptionText: 'It works on all layers to mimic a stable, natural tear',
        isCorrect: false,
        explanation: 'Tearshield supports all layers.',
      ),
      QuizAnswerEvaluationEntity(
        questionId: 'q2',
        questionText: 'Shelf life after opening',
        selectedOptionText: '3 months',
        correctOptionText: '3 months',
        isCorrect: true,
        explanation: 'Keep 3 months after opening.',
      ),
    ],
  );

  setUpAll(loadRenderFonts);

  for (final w in [390.0, 360.0]) {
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
