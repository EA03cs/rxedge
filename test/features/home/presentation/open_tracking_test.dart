import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rxedge/features/home/data/repositories/home_repository_impl.dart';
import 'package:rxedge/features/home/domain/repositories/home_repository.dart';
import 'package:rxedge/features/home/presentation/open_tracking.dart';

class MockHomeRepository extends Mock implements HomeRepository {}

void main() {
  late MockHomeRepository repo;

  setUp(() {
    repo = MockHomeRepository();
    when(() => repo.recordLessonOpen(any())).thenAnswer((_) async {});
    when(() => repo.recordMaterialOpen(any())).thenAnswer((_) async {});
  });

  Widget harness(void Function(WidgetRef) track) => ProviderScope(
        overrides: [homeRepositoryProvider.overrideWithValue(repo)],
        child: MaterialApp(
          home: Consumer(
            builder: (context, ref, _) => TextButton(
              onPressed: () => track(ref),
              child: const Text('open'),
            ),
          ),
        ),
      );

  testWidgets('a lesson open reaches the repository once', (tester) async {
    await tester.pumpWidget(harness((ref) => trackLessonOpened(ref, 'les_1')));
    await tester.tap(find.text('open'));
    await tester.pump();

    verify(() => repo.recordLessonOpen('les_1')).called(1);
  });

  testWidgets('a material open reaches the repository once', (tester) async {
    await tester.pumpWidget(
      harness((ref) => trackMaterialOpened(ref, 'mat_1')),
    );
    await tester.tap(find.text('open'));
    await tester.pump();

    verify(() => repo.recordMaterialOpen('mat_1')).called(1);
  });

  testWidgets('an empty or blank id is never sent', (tester) async {
    await tester.pumpWidget(harness((ref) {
      trackLessonOpened(ref, '');
      trackLessonOpened(ref, '   ');
      trackMaterialOpened(ref, null);
    }));
    await tester.tap(find.text('open'));
    await tester.pump();

    verifyNever(() => repo.recordLessonOpen(any()));
    verifyNever(() => repo.recordMaterialOpen(any()));
  });
}
