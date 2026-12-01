import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rxedge/app/l10n/l10n.dart';
import 'package:rxedge/features/learn/domain/entities/learning_entities.dart';
import 'package:rxedge/features/learn/presentation/screens/product_learning_screen.dart';

void main() {
  const sampleRohtoProduct = ProductLearningEntity(
    id: 'prod-dry-aid',
    name: 'Rohto Dry Aid',
    therapeuticArea: 'Ophthalmology',
    positioning: ProductPositioningEntity(
      keyMessage: 'Fast acting, long lasting relief for dry eye',
      targetDoctors: ['Ophthalmologists', 'Optometrists'],
      targetPatient:
          'Patients with severe Dryness including Meibomian Gland Dysfunction (MGD)',
      keyBenefits: [
        'Unique with all the ingredients especially Menthol and Sesame oil.',
      ],
      dosageHighlights: ['Convenient 10 ml container.'],
      proofPoints: ['Relieves symptoms up to 12 hours.'],
    ),
    competitors: [],
    lessons: [],
    packShots: [
      ProductPackShotEntity(
        id: 'ps_1',
        title: 'Front Packshot',
        imageUrl: 'https://drive.google.com/uc?id=sample_packshot_1',
      ),
      ProductPackShotEntity(
        id: 'ps_2',
        title: 'Bottle Packshot',
        imageUrl: 'https://drive.google.com/uc?id=sample_packshot_2',
      ),
    ],
    supportingStudies: [
      SupportingStudyEntity(
        id: 'study_1',
        title: 'Clinical Evaluation of Rohto Dry Aid vs Systane Ultra',
        fileUrl: 'https://drive.google.com/file/d/sample_study/view',
      ),
    ],
    faqs: [
      ProductFaqEntity(
        id: 'faq_1',
        question: 'What does TEARSHIELD TECHNOLOGY mean?',
        answer:
            'Restores and lubricates the natural tear film for long-lasting relief.',
      ),
      ProductFaqEntity(
        id: 'faq_2',
        question: 'Why do you use Menthol?',
        answer:
            'Menthol stimulates the meibomian glands, making it suitable for MGD.',
      ),
    ],
  );

  Widget buildEnglishScreen() {
    return const ProviderScope(
      child: MaterialApp(
        themeMode: ThemeMode.light,
        locale: Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: [Locale('en')],
        home: ProductLearningScreen(product: sampleRohtoProduct),
      ),
    );
  }

  void tall(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  group('ProductLearningScreen (v2 single scrolling page)', () {
    testWidgets('renders hero, section chips and the sheet sections', (
      tester,
    ) async {
      tall(tester);
      await tester.pumpWidget(buildEnglishScreen());
      await tester.pumpAndSettle();

      expect(find.text('Rohto Dry Aid'), findsWidgets);
      for (final c in [
        'Overview',
        'Positioning',
        'Messaging',
        'Benefits',
        'Studies',
      ]) {
        expect(find.text(c), findsOneWidget);
      }
      expect(find.text('PACK SHOT'), findsOneWidget);
      expect(find.text('KEY POSITIONING'), findsOneWidget);
      expect(find.text('TARGET PATIENT'), findsOneWidget);
      expect(
        find.text(
          'Patients with severe Dryness including Meibomian Gland Dysfunction (MGD)',
        ),
        findsOneWidget,
      );
      expect(find.text('KEY BENEFITS'), findsOneWidget);
      expect(
        find.text(
          'Unique with all the ingredients especially Menthol and Sesame oil.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('renders studies and expandable FAQs', (tester) async {
      tall(tester);
      await tester.pumpWidget(buildEnglishScreen());
      await tester.pumpAndSettle();

      expect(find.text('SUPPORTING STUDIES'), findsOneWidget);
      expect(
        find.text('Clinical Evaluation of Rohto Dry Aid vs Systane Ultra'),
        findsOneWidget,
      );
      expect(find.byTooltip('Open Study'), findsOneWidget);

      expect(find.text('FAQ \u00b7 2 QUESTIONS'), findsOneWidget);
      expect(
        find.text('1. What does TEARSHIELD TECHNOLOGY mean?'),
        findsOneWidget,
      );
      // First FAQ starts open.
      expect(
        find.text(
          'Restores and lubricates the natural tear film for long-lasting relief.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('2. Why do you use Menthol?'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Menthol stimulates the meibomian glands, making it suitable for MGD.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('study without a file shows no Open Study icon', (
      tester,
    ) async {
      tall(tester);
      final placeholderProduct = sampleRohtoProduct.copyWith(
        supportingStudies: const [
          SupportingStudyEntity(
            id: 'study_placeholder',
            title: 'Studies will be added',
            fileUrl: '',
          ),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            themeMode: ThemeMode.light,
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: const [Locale('en')],
            home: ProductLearningScreen(product: placeholderProduct),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Studies will be added'), findsOneWidget);
      expect(find.byTooltip('Open Study'), findsNothing);
    });

    testWidgets('chip tap keeps the page on that section', (tester) async {
      tall(tester);
      await tester.pumpWidget(buildEnglishScreen());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Benefits'));
      await tester.pumpAndSettle();
      expect(find.text('KEY BENEFITS'), findsOneWidget);
    });
  });
}
