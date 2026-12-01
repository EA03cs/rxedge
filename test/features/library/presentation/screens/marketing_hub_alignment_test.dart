import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rxedge/app/l10n/l10n.dart';
import 'package:rxedge/core/utils/result.dart';
import 'package:rxedge/features/library/data/repositories/library_repository_impl.dart';
import 'package:rxedge/features/library/domain/entities/material_item_entity.dart';
import 'package:rxedge/features/library/domain/repositories/library_repository.dart';
import 'package:rxedge/features/library/presentation/screens/library_screen.dart';

class MockLibraryRepository extends Mock implements LibraryRepository {}

void main() {
  late MockLibraryRepository mockRepo;

  final rohtoMaterials = [
    // 1. Rohto Dry Aid Brochure with Google Drive Link and Q4 2026 badge
    MaterialItemEntity(
      id: 'mat-rohto-dry-aid',
      title: 'Rohto Dry Aid Clinical Brochure',
      productName: 'Rohto Dry Aid',
      category: MaterialCategory.brochure,
      fileType: MaterialFileType.pdf,
      fileSizeBytes: 2500000,
      updatedAt: DateTime(2026, 11, 15),
      quarter: 4,
      year: 2026,
      fileUrl: 'https://drive.google.com/file/d/sample_dry_aid_brochure/view?usp=drive_link',
      badge: MaterialBadge.none,
      isFavorite: false,
      downloadState: const NotDownloaded(),
      viewCount: 45,
      description: 'Rohto Dry Aid official detailing brochure',
    ),
    // 2. Rohto Aqua Brochure (Missing link in Excel -> Coming Soon)
    MaterialItemEntity(
      id: 'mat-rohto-aqua',
      title: 'Rohto Aqua Brochure',
      productName: 'Rohto Aqua',
      category: MaterialCategory.brochure,
      fileType: MaterialFileType.pdf,
      fileSizeBytes: 0,
      updatedAt: DateTime(2026, 11, 15),
      quarter: 4,
      year: 2026,
      fileUrl: null, // Missing link in Excel
      badge: MaterialBadge.none,
      isFavorite: false,
      downloadState: const NotDownloaded(),
      viewCount: 12,
      description: 'Rohto Aqua official brochure',
    ),
  ];

  setUp(() {
    mockRepo = MockLibraryRepository();
    when(() => mockRepo.getMaterials(forceRefresh: any(named: 'forceRefresh')))
        .thenAnswer((_) async => Result.success(rohtoMaterials));
  });

  Widget buildScreen() {
    return ProviderScope(
      overrides: [libraryRepositoryProvider.overrideWithValue(mockRepo)],
      child: const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: LibraryScreen(),
      ),
    );
  }

  Future<void> pumpScreen(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(buildScreen());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
  }

  group('Marketing Hub (v2 Clear Sight)', () {
    testWidgets('renders v2 layout with data-driven pills, rows and footer',
        (tester) async {
      await pumpScreen(tester);

      expect(
        find.text('Brochures, visual aids and e-detailed slides. Updated quarterly.'),
        findsOneWidget,
      );
      expect(find.text('1 \u00b7 SELECT A PRODUCT'), findsOneWidget);
      expect(find.text('2 \u00b7 BROCHURES'), findsOneWidget);
      // Pills come from the product names in the returned materials.
      expect(find.text('Rohto Dry Aid'), findsOneWidget);
      expect(find.text('Rohto Aqua'), findsOneWidget);
      // Default selection is Dry Aid: its brochure row is shown.
      expect(find.text('Rohto Dry Aid Clinical Brochure'), findsOneWidget);
      expect(find.text('PDF'), findsOneWidget);
      // Last update month comes from the newest material date.
      expect(
        find.text('Materials are updated every quarter. Last update: November.'),
        findsOneWidget,
      );
    });

    testWidgets('v2 page has no search bar, filter chips or Download button',
        (tester) async {
      await pumpScreen(tester);

      expect(find.text('Search materials, monographs, trials...'), findsNothing);
      expect(find.text('Favorites'), findsNothing);
      expect(find.text('Downloaded'), findsNothing);
      expect(find.text('Download'), findsNothing);
    });

    testWidgets('selecting Rohto Aqua shows a greyed Soon row when it has no file',
        (tester) async {
      await pumpScreen(tester);

      await tester.tap(find.text('Rohto Aqua'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Rohto Aqua Brochure'), findsOneWidget);
      expect(find.text('Not available yet'), findsOneWidget);
      expect(find.text('Soon'), findsOneWidget);
    });
  });
}
