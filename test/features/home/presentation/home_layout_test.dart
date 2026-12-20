import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rxedge/core/utils/result.dart';
import 'package:rxedge/features/auth/domain/entities/user_entity.dart';
import 'package:rxedge/features/auth/presentation/controllers/auth_controller.dart';
import 'package:rxedge/features/home/data/models/home_dashboard_dto.dart';
import 'package:rxedge/features/home/data/repositories/home_repository_impl.dart';
import 'package:rxedge/features/home/domain/entities/home_dashboard_entity.dart';
import 'package:rxedge/features/home/domain/repositories/home_repository.dart';
import 'package:rxedge/features/home/presentation/screens/home_screen.dart';
import 'package:rxedge/features/home/presentation/widgets/home_banner_carousel.dart';
import 'package:rxedge/features/home/presentation/widgets/home_latest_products_section.dart';
import 'package:rxedge/features/home/presentation/widgets/home_latest_updates.dart';
import 'package:rxedge/features/home/presentation/widgets/home_spotlight_banner.dart';
import 'package:rxedge/features/learn/domain/entities/learning_entities.dart';
import 'package:rxedge/features/learn/presentation/controllers/learn_controller.dart';

import '../../../support/render_harness.dart';
import '../../../support/rohto_seed_data.dart';

class MockHomeRepository extends Mock implements HomeRepository {}

class FakeAuthController extends AuthController {
  final AuthState _initialState;
  FakeAuthController(this._initialState);

  @override
  AuthState build() => _initialState;
}

class SeededLearnController extends LearnController {
  @override
  Future<List<ProductLearningEntity>> build() async =>
      RohtoSeedData.products.map((p) => p.toDomain()).toList();
}

const _user = UserEntity(
  id: 'usr_01',
  email: 'rep@rxedge.com',
  employeeId: 'MR-4402',
  displayName: 'Alex Morgan',
  role: 'Senior Medical Representative',
  territory: 'Cardio-Metabolic North',
  token: 'jwt_mock_token',
);

HomeDashboardEntity _dashboard({
  List<HomeSectionEntity> sections = const [],
  List<HomeBannerEntity> spotlights = const [],
}) =>
    HomeDashboardEntity(
      recommendedProduct: const RecommendedProductEntity(
        id: 'prod-rohto-dry-aid',
        productName: 'Rohto Dry Aid',
        therapeuticArea: 'Ophthalmology (Dry Eye)',
        description: 'Tearshield restoration.',
        videoUrl: 'https://cdn.example.com/clip.mp4',
      ),
      challenge: const MonthlyChallengeEntity(
        id: 'chal_dec',
        title: 'Dry Eye Knowledge Blitz',
        daysLeft: 6,
        progress: 0.72,
        currentRank: 3,
        totalParticipants: 28,
      ),
      objection: const DoctorObjectionEntity(
        id: 'obj_1',
        doctorQuote: 'My patients say the drops sting at first.',
        doctorName: 'Dr. Hana Farouk',
        specialty: 'Consultant Ophthalmologist',
        productConcerned: 'Rohto Dry Aid',
        responseSummary: 'Explain the pH-balanced formulation.',
      ),
      recentMaterials: const [],
      latestUpdates: [
        HomeUpdateEntity(
          kind: HomeUpdateKind.material,
          id: 'mat_9',
          title: 'Rohto Dry Aid Phase IV Tear-Film Sub-study',
          productName: 'Rohto Dry Aid',
          occurredAt: DateTime(2026, 12, 17),
          fileUrl: 'https://cdn.example.com/mat_9.pdf',
          mimeType: 'application/pdf',
        ),
      ],
      latestProducts: const [
        RecommendedProductEntity(
          id: 'prod-rohto-dry-aid',
          productName: 'Rohto Dry Aid',
          therapeuticArea: 'Ophthalmology (Dry Eye)',
          description: 'Tearshield restoration.',
        ),
      ],
      banners: const [
        HomeBannerEntity(
          imageUrl: 'https://cdn.example.com/banner-1.png',
          title: 'Focus on Rohto Dry Aid',
          placement: 'carousel',
        ),
      ],
      spotlightBanners: spotlights,
      homeSections: sections,
      stats: const RepStatsEntity(
        points: 350,
        streakDays: 7,
        quizzesCompleted: 18,
        completedLessons: 4,
        totalLessons: 10,
      ),
    );

void main() {
  setUpAll(() {
    registerFallbackValue(HomeBannerEntity(imageUrl: ''));
  });

  group('Home layout from the payload', () {
    test('nothing saved: every section visible and the built-in order wins', () {
      final dashboard = _dashboard();
      expect(dashboard.sectionVisible('latest_products'), isTrue);
      expect(
        dashboard.orderedSections(const ['banners', 'latest_updates']),
        ['banners', 'latest_updates'],
      );
    });

    test('a hidden section is not visible and is dropped from the order', () {
      final dashboard = _dashboard(
        sections: const [
          HomeSectionEntity(key: 'latest_products', visible: false, order: 0),
          HomeSectionEntity(key: 'banners', visible: true, order: 1),
        ],
      );
      expect(dashboard.sectionVisible('latest_products'), isFalse);
      expect(
        dashboard.orderedSections(const ['banners', 'latest_products']),
        ['banners'],
      );
    });

    test('the dashboard order is kept, and a key it never mentions still shows',
        () {
      final dashboard = _dashboard(
        sections: const [
          HomeSectionEntity(key: 'for_you', visible: true, order: 0),
          HomeSectionEntity(key: 'latest_updates', visible: true, order: 1),
        ],
      );
      expect(
        dashboard.orderedSections(const ['latest_updates', 'for_you', 'banners']),
        ['for_you', 'latest_updates', 'banners'],
      );
    });

    test('the DTO reads homeLayout and spotlightBanners from the payload', () {
      final dto = HomeDashboardDto.fromJson({
        'recommendedProduct': {'id': 'p1', 'name': 'Rohto Dry Aid'},
        'homeLayout': {
          'sections': [
            {'key': 'product_spotlight', 'visible': true, 'order': 0},
            {'key': 'latest_updates', 'visible': false, 'order': 1},
          ],
        },
        'spotlightBanners': [
          {
            'imageUrl': 'https://cdn.example.com/spot.png',
            'title': 'Cardura XL',
            'buttonLabel': 'Watch the clip',
            'placement': 'spotlight',
            'targetType': 'product',
            'targetId': 'p9',
            'product': {
              'id': 'p9',
              'name': 'Cardura XL',
              'videoUrl': 'https://cdn.example.com/cardura.mp4',
            },
          },
        ],
      });

      final domain = dto.toDomain();
      expect(domain.homeSections.first.key, 'product_spotlight');
      expect(domain.sectionVisible('latest_updates'), isFalse);
      expect(domain.spotlightBanners, hasLength(1));
      expect(domain.spotlightBanners.first.isSpotlight, isTrue);
      expect(domain.spotlightBanners.first.productId, 'p9');
      expect(domain.spotlightBanners.first.hasVideo, isTrue);
    });
  });

  group('Home renders the dashboard order', () {
    Future<void> render(
      WidgetTester tester, {
      required HomeDashboardEntity dashboard,
      required Future<void> Function() check,
    }) async {
      final repo = MockHomeRepository();
      when(() => repo.recordLessonOpen(any())).thenAnswer((_) async {});
      when(() => repo.recordMaterialOpen(any())).thenAnswer((_) async {});
      when(() => repo.getHomeDashboard(forceRefresh: any(named: 'forceRefresh')))
          .thenAnswer((_) async => Result.success(dashboard));

      tester.view.physicalSize = const Size(780, 4000);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await loadRenderFonts();
      await tester.pumpWidget(
        renderApp(
          const HomeScreen(),
          overrides: [
            homeRepositoryProvider.overrideWithValue(repo),
            authControllerProvider.overrideWith(
              () => FakeAuthController(const AuthAuthenticated(user: _user)),
            ),
            learnControllerProvider.overrideWith(SeededLearnController.new),
          ],
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);

      await check();

      // Tear the tree down inside the test so no timer outlives it.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    }

    testWidgets('by default a banner sits under the search bar, above Quick start',
        (tester) async {
      await render(tester, dashboard: _dashboard(), check: () async {
        final banner = tester.getTopLeft(find.byType(HomeBannerCarousel));
        final quickStart = tester.getTopLeft(find.text('Quick start'));
        expect(banner.dy, lessThan(quickStart.dy));
      });
    });

    testWidgets('the payload order decides what comes first', (tester) async {
      await render(
        tester,
        dashboard: _dashboard(
          sections: const [
            HomeSectionEntity(key: 'latest_products', visible: true, order: 0),
            HomeSectionEntity(key: 'latest_updates', visible: true, order: 1),
          ],
        ),
        check: () async {
          final products =
              tester.getTopLeft(find.byType(HomeLatestProductsSection));
          final updates =
              tester.getTopLeft(find.byType(HomeLatestUpdatesSection));
          expect(products.dy, lessThan(updates.dy));
        },
      );
    });

    testWidgets('a hidden section leaves the screen', (tester) async {
      await render(
        tester,
        dashboard: _dashboard(
          sections: const [
            HomeSectionEntity(key: 'latest_products', visible: true, order: 0),
            HomeSectionEntity(key: 'latest_updates', visible: false, order: 1),
          ],
        ),
        check: () async {
          expect(find.byType(HomeLatestProductsSection), findsOneWidget);
          expect(find.byType(HomeLatestUpdatesSection), findsNothing);
        },
      );
    });

    testWidgets('a live spotlight banner replaces the computed product card',
        (tester) async {
      await render(
        tester,
        dashboard: _dashboard(
          spotlights: const [
            HomeBannerEntity(
              imageUrl: 'https://cdn.example.com/spot.png',
              title: 'Cardura XL - one key message',
              subtitle: 'Three points for your next call',
              buttonLabel: 'Watch the clip',
              placement: 'spotlight',
              targetType: 'product',
              targetId: 'p9',
              productName: 'Cardura XL',
              productVideoUrl: 'https://cdn.example.com/cardura.mp4',
            ),
          ],
        ),
        check: () async {
          expect(find.byType(HomeSpotlightBanner), findsOneWidget);
          expect(find.text('Cardura XL - one key message'), findsOneWidget);
          expect(find.text('Watch the clip'), findsOneWidget);
        },
      );
    });
  });
}
