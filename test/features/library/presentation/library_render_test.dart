import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:rxedge/features/library/domain/entities/material_item_entity.dart';
import 'package:rxedge/features/library/presentation/controllers/library_controller.dart';
import 'package:rxedge/features/library/presentation/screens/library_screen.dart';

import '../../../support/render_harness.dart';

class _FakeLibraryController extends LibraryController {
  @override
  Future<LibraryState> build() async => LibraryState(
        allMaterials: [
          MaterialItemEntity(
            id: 'b1',
            title: 'Rohto Dry Aid brochure',
            productName: 'Rohto Dry Aid',
            category: MaterialCategory.brochure,
            fileType: MaterialFileType.pdf,
            fileSizeBytes: 2400000,
            updatedAt: DateTime(2026, 11, 20),
            description: 'Product brochure',
            pageCount: 6,
            fileUrl: 'https://example.com/a.pdf',
            badge: MaterialBadge.newRelease,
          ),
          MaterialItemEntity(
            id: 'e1',
            title: 'E-detailed slides',
            productName: 'Rohto Dry Aid',
            category: MaterialCategory.edetail,
            fileType: MaterialFileType.edetailSlides,
            fileSizeBytes: 0,
            updatedAt: DateTime(2026, 11, 2),
            description: 'Supporting studies',
            pageCount: 12,
          ),
          MaterialItemEntity(
            id: 'p1',
            title: 'Rohto Cool brochure',
            productName: 'Rohto Cool',
            category: MaterialCategory.brochure,
            fileType: MaterialFileType.pdf,
            fileSizeBytes: 1800000,
            updatedAt: DateTime(2026, 10, 2),
            description: 'Product brochure',
            fileUrl: 'https://example.com/b.pdf',
          ),
        ],
        selectedProduct: 'Rohto Dry Aid',
      );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  for (final w in [390.0, 360.0]) {
    testWidgets('library renders at ${w.toInt()}', (tester) async {
      await loadRenderFonts();
      await renderAt(
        tester,
        renderApp(const LibraryScreen(), overrides: [
          libraryControllerProvider.overrideWith(_FakeLibraryController.new),
        ]),
        name: const String.fromEnvironment('RX_TAG', defaultValue: 'library'),
        width: w,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
