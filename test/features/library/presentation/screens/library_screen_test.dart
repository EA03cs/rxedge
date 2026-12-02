import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rxedge/app/l10n/l10n.dart';
import 'package:rxedge/app/theme/theme.dart';
import 'package:rxedge/core/utils/result.dart';
import 'package:rxedge/core/widgets/rx_backdrop.dart';
import 'package:rxedge/features/library/data/repositories/library_repository_impl.dart';
import 'package:rxedge/features/library/domain/entities/material_item_entity.dart';
import 'package:rxedge/features/library/domain/repositories/library_repository.dart';
import 'package:rxedge/features/library/presentation/screens/library_screen.dart';
import 'package:rxedge/features/library/presentation/widgets/library_v2_widgets.dart';

class MockLibraryRepository extends Mock implements LibraryRepository {}

void main() {
  late MockLibraryRepository mockRepository;
  late Directory tempDir;
  late File fileMat02;
  late List<MaterialItemEntity> testMaterials;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('rxedge_screen_test_');
    fileMat02 = File('${tempDir.path}/mat_02.bin')..writeAsStringSync('slides');
    addTearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    testMaterials = [
      MaterialItemEntity(
        id: 'mat_01',
        title: 'Cardura XL Prescribing Monograph',
        productName: 'Cardura XL',
        category: MaterialCategory.brochure,
        fileType: MaterialFileType.pdf,
        fileSizeBytes: 3400000,
        updatedAt: DateTime(2026, 11, 4),
        badge: MaterialBadge.updated,
        isFavorite: false,
        downloadState: const NotDownloaded(),
        viewCount: 140,
        description: 'Comprehensive pharmacokinetics.',
      ),
      MaterialItemEntity(
        id: 'mat_02',
        title: 'AtorvaCare SAMS Management Slide Deck',
        productName: 'AtorvaCare 20mg',
        category: MaterialCategory.edetail,
        fileType: MaterialFileType.edetailSlides,
        fileSizeBytes: 12000000,
        updatedAt: DateTime(2026, 11, 7),
        badge: MaterialBadge.newRelease,
        isFavorite: true,
        downloadState: Downloaded(DateTime.now()),
        localFilePath: fileMat02.path,
        viewCount: 88,
        description: 'Statin adherence clinical presentation.',
      ),
    ];

    mockRepository = MockLibraryRepository();
  });

  Widget buildTestableScreen(Widget child) {
    return ProviderScope(
      overrides: [
        libraryRepositoryProvider.overrideWithValue(mockRepository),
      ],
      child: MaterialApp(
        theme: RxTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: child,
      ),
    );
  }

  group('LibraryScreen Widget Tests', () {
    testWidgets('shows only product names present in the data as pills',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      when(() => mockRepository.getMaterials(forceRefresh: any(named: 'forceRefresh')))
          .thenAnswer((_) async => Result.success(testMaterials));

      await tester.pumpWidget(buildTestableScreen(const LibraryScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Cardura XL'), findsOneWidget);
      expect(find.text('AtorvaCare 20mg'), findsOneWidget);
      expect(find.text('Rohto Aqua'), findsNothing);
    });

    testWidgets('shows the empty-state card for a section with no materials',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      when(() => mockRepository.getMaterials(forceRefresh: any(named: 'forceRefresh')))
          .thenAnswer((_) async => Result.success(testMaterials));

      await tester.pumpWidget(buildTestableScreen(const LibraryScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('VISUAL AIDS'), findsOneWidget);
      expect(find.byType(LibraryV2EmptyCard), findsWidgets);
      expect(
        find.descendant(
          of: find.byType(LibraryScreen),
          matching: find.byType(RxBackdrop),
        ),
        findsOneWidget,
      );
    });
  });
}
