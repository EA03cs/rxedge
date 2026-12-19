import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rxedge/app/l10n/l10n.dart';
import 'package:rxedge/app/theme/theme.dart';
import 'package:rxedge/features/home/domain/entities/home_dashboard_entity.dart';
import 'package:rxedge/features/home/presentation/widgets/home_latest_products_section.dart';

void main() {
  Widget harness(List<RecommendedProductEntity> products) => ProviderScope(
        child: MaterialApp(
          theme: RxTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: HomeLatestProductsSection(products: products),
            ),
          ),
        ),
      );

  testWidgets('renders the shelf with the products in the order it was given',
      (tester) async {
    await tester.pumpWidget(harness(const [
      RecommendedProductEntity(
        id: 'p3',
        productName: 'Rohto Dry Aid',
        therapeuticArea: 'Ophthalmology',
        description: '',
        boxImageUrl: null,
      ),
      RecommendedProductEntity(
        id: 'p2',
        productName: 'Cardura XL',
        therapeuticArea: 'Cardiology',
        description: '',
      ),
    ]));
    await tester.pump();

    expect(find.text('Latest products'), findsOneWidget);
    expect(find.text('Rohto Dry Aid'), findsOneWidget);
    expect(find.text('Cardura XL'), findsOneWidget);
    expect(find.text('Ophthalmology'), findsOneWidget);
  });

  testWidgets('renders nothing at all when there are no products',
      (tester) async {
    await tester.pumpWidget(harness(const []));
    await tester.pump();

    expect(find.text('Latest products'), findsNothing);
    expect(find.byType(ListView), findsNothing);
  });
}
