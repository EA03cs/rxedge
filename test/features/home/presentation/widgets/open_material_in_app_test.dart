import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rxedge/app/l10n/l10n.dart';
import 'package:rxedge/features/home/domain/entities/home_dashboard_entity.dart';
import 'package:rxedge/features/home/presentation/widgets/whats_new_section.dart';
import 'package:rxedge/features/library/presentation/screens/edetail_viewer_screen.dart';
import 'package:rxedge/features/library/presentation/screens/pdf_viewer_screen.dart';

MaterialUpdateEntity _item(String? url) => MaterialUpdateEntity(
      id: 'm1',
      title: 'Brochure',
      specialty: 'Dry Eye',
      badgeType: MaterialBadgeType.newRelease,
      updatedAt: DateTime(2026, 12, 1),
      fileUrl: url,
    );

Future<void> _tapOpen(WidgetTester tester, String? url) async {
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => WhatsNewSection.openItem(context, _item(url)),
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
}
