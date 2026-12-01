import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rxedge/core/utils/result.dart';
import 'package:rxedge/features/library/data/repositories/library_repository_impl.dart';
import 'package:rxedge/features/library/domain/entities/material_item_entity.dart';
import 'package:rxedge/features/library/domain/repositories/library_repository.dart';
import 'package:rxedge/features/library/presentation/screens/library_screen.dart';

import '../../../../support/render_harness.dart';

class MockLibraryRepository extends Mock implements LibraryRepository {}

void main() {
  late MockLibraryRepository mockRepository;
  late Directory tempDir;
  late List<MaterialItemEntity> testMaterials;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('rxedge_dark_render_');
    final fileMat02 = File('${tempDir.path}/mat_02.bin')..writeAsStringSync('slides');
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
    when(() => mockRepository.getMaterials(forceRefresh: any(named: 'forceRefresh')))
        .thenAnswer((_) async => Result.success(testMaterials));
  });

  testWidgets('LibraryScreen dark render at 390', (WidgetTester tester) async {
    await loadRenderFonts();
    await renderAt(
      tester,
      renderApp(
        const LibraryScreen(),
        dark: true,
        overrides: [
          libraryRepositoryProvider.overrideWithValue(mockRepository),
        ],
      ),
      name: 'library_dark',
      width: 390,
      height: 1200,
    );
  });

  testWidgets('LibraryScreen light render at 390 (regression)', (WidgetTester tester) async {
    await loadRenderFonts();
    await renderAt(
      tester,
      renderApp(
        const LibraryScreen(),
        overrides: [
          libraryRepositoryProvider.overrideWithValue(mockRepository),
        ],
      ),
      name: 'library_light',
      width: 390,
      height: 1200,
    );
  });
}
