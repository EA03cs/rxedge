import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rxedge/app/l10n/l10n.dart';
import 'package:rxedge/features/home/presentation/widgets/home_material_opener.dart';
import 'package:rxedge/features/library/presentation/screens/edetail_viewer_screen.dart';
import 'package:rxedge/features/library/presentation/screens/pdf_viewer_screen.dart';

Future<void> _tapOpen(
  WidgetTester tester,
  String? url, {
  String? mimeType,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => openHomeMaterial(
                context,
                id: 'm1',
                title: 'Brochure',
                fileUrl: url,
                productName: 'Dry Eye',
                mimeType: mimeType,
                updatedAt: DateTime(2026, 12, 1),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  testWidgets('uploaded PDF with .pdf url opens the in-app PDF viewer', (tester) async {
    await _tapOpen(tester, 'https://media.example.com/uploads/materials/a.pdf');
    expect(find.byType(PdfViewerScreen), findsOneWidget);
  });

  testWidgets('uploaded file url without extension or with query opens the PDF viewer', (tester) async {
    await _tapOpen(tester, 'https://media.example.com/uploads/materials/a1b2c3?token=x');
    expect(find.byType(PdfViewerScreen), findsOneWidget);
    expect(find.byType(EdetailViewerScreen), findsNothing);
  });

  testWidgets('an image mime type opens the image viewer even without an extension', (tester) async {
    await _tapOpen(
      tester,
      'https://media.example.com/uploads/materials/a1b2c3',
      mimeType: 'image/png',
    );
    expect(find.byType(PdfViewerScreen), findsNothing);
  });

  testWidgets('a .pptx material opens the e-detail deck viewer', (tester) async {
    await _tapOpen(tester, 'https://media.example.com/uploads/materials/deck.pptx');
    expect(find.byType(EdetailViewerScreen), findsOneWidget);
  });
}
