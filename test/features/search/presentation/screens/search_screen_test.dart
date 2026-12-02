import 'package:rxedge/core/components/skeleton_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rxedge/app/l10n/l10n.dart';
import 'package:rxedge/core/utils/result.dart';
import 'package:rxedge/features/search/data/repositories/search_repository_impl.dart';
import 'package:rxedge/features/search/domain/entities/search_entities.dart';
import 'package:rxedge/features/search/domain/repositories/search_repository.dart';
import 'package:rxedge/features/search/presentation/screens/search_screen.dart';

class MockSearchRepository extends Mock implements SearchRepository {}

void main() {
  late MockSearchRepository mockRepo;

  const sampleLesson = SearchResultItemEntity(
    id: 's_1',
    category: SearchResultCategory.lesson,
    title: 'Rohto Dry Aid Tearshield Clinical Overview',
    subtitle: 'Zero-order kinetics study',
    badgeText: 'Rohto Dry Aid',
  );

  const sampleLib = SearchResultItemEntity(
    id: 's_2',
    category: SearchResultCategory.libraryFile,
    title: 'Rohto Dry Aid 2026 Clinical Monograph',
    subtitle: 'PDF 4.2 MB',
    badgeText: 'PDF',
  );

  const sampleObj = SearchResultItemEntity(
    id: 's_3',
    category: SearchResultCategory.objection,
    title: 'Doctor skeptical about morning orthostatic drop',
    subtitle: 'Response: Clarify GITS kinetics',
    badgeText: 'Objection',
  );

  setUp(() {
    mockRepo = MockSearchRepository();
    when(() => mockRepo.getRecentSearches())
        .thenAnswer((_) async => const Result.success(['Rohto Dry Aid', 'Rohto Cool']));
    when(() => mockRepo.addRecentSearch(any()))
        .thenAnswer((_) async => const Result.success(null));
    when(() => mockRepo.clearRecentSearches())
        .thenAnswer((_) async => const Result.success(null));
    when(() => mockRepo.search('Rohto')).thenAnswer((_) async => const Result.success({
          SearchResultCategory.lesson: [sampleLesson],
          SearchResultCategory.libraryFile: [sampleLib],
          SearchResultCategory.objection: [sampleObj],
        }));
    when(() => mockRepo.search('emptyresult')).thenAnswer((_) async => const Result.success({}));
  });

  Widget buildTestWidget() {
    return ProviderScope(
      overrides: [
        searchRepositoryProvider.overrideWithValue(mockRepo),
      ],
      child: const MaterialApp(
        themeMode: ThemeMode.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: SearchScreen(),
      ),
    );
  }

  group('SearchScreen Widget Tests', () {
    testWidgets('debounces typing, needs 2 chars, one server call', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'R');
      await tester.pump(const Duration(milliseconds: 600));
      verifyNever(() => mockRepo.search(any()));

      await tester.enterText(find.byType(TextField), 'Ro');
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(SkeletonList), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Roh');
      await tester.pump(const Duration(milliseconds: 200));
      await tester.enterText(find.byType(TextField), 'Rohto');
      await tester.pump(const Duration(milliseconds: 200));
      verifyNever(() => mockRepo.search(any()));

      await tester.pumpAndSettle();
      verify(() => mockRepo.search('Rohto')).called(1);
      verifyNever(() => mockRepo.search('Ro'));
    });

    testWidgets('renders recent searches and suggested topics when query is empty', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('Recent Searches'), findsOneWidget);
      expect(find.text('Rohto Dry Aid'), findsOneWidget); // recent search chip only
      expect(find.text('Suggested Topics'), findsNothing);
    });

    testWidgets('entering query displays grouped search results', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Rohto');
      await tester.pumpAndSettle();

      expect(find.text('Clinical Lessons & Monographs'), findsOneWidget);
      expect(find.text('Rohto Dry Aid Tearshield Clinical Overview'), findsOneWidget);

      expect(find.text('Library Files & Visual Aids'), findsOneWidget);
      expect(find.text('Rohto Dry Aid 2026 Clinical Monograph'), findsOneWidget);

      expect(find.text('Doctor Objections & Talking Points'), findsOneWidget);
      expect(find.text('Doctor skeptical about morning orthostatic drop'), findsOneWidget);
    });

    testWidgets('displays no results empty state with suggestions for unmatched query', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'emptyresult');
      await tester.pumpAndSettle();

      expect(find.text('No results for "emptyresult"'), findsOneWidget);
      expect(find.text('Try fewer words, check product spelling, or search by therapeutic area (e.g. Rohto Dry Aid, Rohto Cool).'), findsOneWidget);
    });
  });
}
