import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rxedge/app/l10n/l10n.dart';
import 'package:rxedge/core/utils/result.dart';
import 'package:rxedge/features/feedback/data/repositories/feedback_repository_impl.dart';
import 'package:rxedge/features/feedback/domain/entities/feedback_entities.dart';
import 'package:rxedge/features/feedback/domain/repositories/feedback_repository.dart';
import 'package:rxedge/features/feedback/presentation/screens/feedback_form_screen.dart';
import 'package:rxedge/features/feedback/presentation/screens/feedback_success_screen.dart';

class MockFeedbackRepository extends Mock implements FeedbackRepository {}

void main() {
  late MockFeedbackRepository mockRepo;

  setUpAll(() {
    registerFallbackValue(FeedbackType.doctorObjection);
    registerFallbackValue(
      FeedbackItemEntity(
        id: '',
        type: FeedbackType.doctorObjection,
        title: '',
        submittedAt: DateTime(2026, 1, 1),
      ),
    );
    registerFallbackValue(
      const FeedbackDraftEntity(type: FeedbackType.doctorObjection),
    );
  });

  setUp(() {
    mockRepo = MockFeedbackRepository();
    when(() => mockRepo.saveDraft(any())).thenAnswer((_) async => const Result.success(null));
    when(() => mockRepo.clearDraft(any())).thenAnswer((_) async => const Result.success(null));
  });

  Widget buildTestWidget({
    FeedbackType type = FeedbackType.doctorObjection,
    FeedbackDraftEntity? draft,
  }) {
    when(() => mockRepo.getDraft(type)).thenAnswer((_) async => Result.success(draft));

    return ProviderScope(
      overrides: [
        feedbackRepositoryProvider.overrideWithValue(mockRepo),
      ],
      child: MaterialApp(
        themeMode: ThemeMode.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: FeedbackFormScreen(type: type),
      ),
    );
  }

  group('FeedbackFormScreen Widget Tests', () {
    testWidgets('shows v2 steps and validation error when empty', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('1 · CHOOSE AN OPTION'), findsOneWidget);
      expect(find.text('2 · PLEASE DESCRIBE OBJECTION/ACTIVITY'), findsOneWidget);
      expect(find.text('3 · ATTACH A PHOTO (OPTIONAL)'), findsOneWidget);

      await tester.ensureVisible(find.text('4 · Submit'));
      await tester.tap(find.text('4 · Submit'));
      await tester.pumpAndSettle();

      expect(find.text('This field is required'), findsOneWidget);
    });

    testWidgets('restores saved draft text', (tester) async {
      const savedDraft = FeedbackDraftEntity(
        type: FeedbackType.doctorObjection,
        objection: 'High cost vs generic',
      );
      await tester.pumpWidget(buildTestWidget(draft: savedDraft));
      await tester.pumpAndSettle();

      expect(find.text('High cost vs generic'), findsOneWidget);
    });

    testWidgets('submits form and navigates to FeedbackSuccessScreen', (tester) async {
      final sampleSubmitted = FeedbackItemEntity(
        id: 'fb_123',
        type: FeedbackType.doctorObjection,
        title: 'Doctor objection test',
        submittedAt: DateTime.now(),
        status: FeedbackStatus.sent,
        objection: 'Doctor objection test',
      );
      when(() => mockRepo.submitFeedback(any())).thenAnswer((_) async => Result.success(sampleSubmitted));

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'Doctor objection test for clinical review');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('4 · Submit'));
      await tester.tap(find.text('4 · Submit'));
      await tester.pumpAndSettle();

      expect(find.byType(FeedbackSuccessScreen), findsOneWidget);
      expect(find.text('Submitted, thank you'), findsOneWidget);
      expect(find.text('Send another'), findsOneWidget);
      expect(find.text('Back to Rep Voice'), findsOneWidget);
    });

    testWidgets('always shows the photo Add tile', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();
      expect(find.text('Add'), findsOneWidget);
    });
  });
}
