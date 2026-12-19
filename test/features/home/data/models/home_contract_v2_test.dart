import 'package:flutter_test/flutter_test.dart';
import 'package:rxedge/features/home/data/models/home_dashboard_dto.dart';
import 'package:rxedge/features/home/domain/entities/home_dashboard_entity.dart';

/// Contract tests for `GET /api/v1/dashboard/home`.
///
/// The dashboard DTO was streamlined with the home redesign: it now carries
/// `continue_lesson`, `recommended_product`, `challenge`, `objection`,
/// `recent_materials`, `stats` and `homeBanners`. The legacy camelCase backend
/// shape (`continueLearningLesson` + `lessonProgress`) is still read, but the
/// rich `continueLearning` object, `latestUpdates`, `upcomingQuizzes` and
/// `upcomingChallenge` are no longer parsed. These tests pin both shapes so a
/// later change cannot silently drop a field the Home screen reads.

/// v2 snake_case payload — the shape the app caches and the backend sends.
Map<String, dynamic> v2Payload() => {
      'continue_lesson': {
        'id': 'les_cardio_204',
        'product_name': 'AtorvaCare 20mg',
        'lesson_title': 'Managing Statin-Associated Muscle Symptoms (SAMS)',
        'completed_modules': 4,
        'total_modules': 10,
        'estimated_minutes': 6,
      },
      'recommended_product': {
        'id': 'prod_cardura',
        'product_name': 'Cardura XL',
        'therapeutic_area': 'Hypertension & BPH',
        'description': 'GITS sustained BP control.',
        'box_image_url': 'https://cdn.example.com/cardura.png',
      },
      'challenge': {
        'id': 'chal_nov_q4',
        'title': 'Cardiovascular Knowledge Blitz',
        'days_left': 3,
        'progress': 0.72,
        'current_rank': 4,
        'total_participants': 28,
      },
      'objection': {
        'id': 'obj_1',
        'doctor_quote': 'Why switch?',
        'doctor_name': 'Dr. Vance',
        'specialty': 'Cardiologist',
        'product_concerned': 'Cardura XL',
        'response_summary': 'Highlight 24h stability.',
      },
      'recent_materials': [
        {
          'id': 'mat_9',
          'title': 'AtorvaCare Renal Safety Sub-study',
          'specialty': 'Nephrology',
          'badge_type': 'new',
          'updated_at': '2026-12-17T09:30:00.000Z',
          'file_url': 'https://cdn.example.com/mat_9.pdf',
          'thumbnail_url': 'https://cdn.example.com/mat_9.png',
        },
      ],
      'stats': {
        'challengeMarks': 350,
        'currentStreak': 7,
        'completedQuizzes': 18,
      },
      'latest_updates': [
        {
          'kind': 'material',
          'id': 'mat_9',
          'title': 'AtorvaCare Phase IV Renal Safety Sub-study',
          'fileUrl': 'https://cdn.example.com/mat_9.pdf',
          'isNewEdition': true,
          'occurredAt': '2026-12-17T09:30:00.000Z',
        },
      ],
      'upcoming_quizzes': [
        {
          'id': 'quiz_1',
          'title': 'Cardio recall sprint',
          'status': 'open',
          'endDate': '2026-12-24T00:00:00.000Z',
          'questionsCount': 5,
          'challengeMarksReward': 25,
        },
      ],
      'latest_products': [
        {
          'id': 'prod_rohto',
          'brandCode': 'ROHTO-DRY-AID',
          'name': 'Rohto Dry Aid',
          'therapeutic_area': 'Ophthalmology',
          'therapeuticAreaName': 'Ophthalmology (Dry Eye)',
          'box_image_url': 'https://cdn.example.com/rohto.png',
          'key_message': 'Tearshield restoration.',
        },
        {
          'id': 'prod_cardura',
          'name': 'Cardura XL',
          'therapeutic_area': 'Cardiology',
          'box_image_url': 'https://cdn.example.com/cardura.png',
        },
      ],
      'upcoming_challenge': {
        'id': 'chal_jan',
        'title': 'January Field Sprint',
        'startDate': '2027-01-01T00:00:00.000Z',
      },
      'unread_notification_count': 3,
      'homeBanners': [
        {
          'id': 'ban_1',
          'imageUrl': 'https://cdn.example.com/banner.png',
          'title': 'Focus on Cardura XL',
          'buttonLabel': 'Open',
          'placement': 'carousel',
        },
        {
          'id': 'ban_legacy',
          'imageUrl': 'https://cdn.example.com/legacy.png',
          'targetRoute': '/library',
          'placement': 'slot',
        },
      ],
    };

/// Legacy camelCase payload from the pre-redesign backend.
Map<String, dynamic> legacyPayload() => {
      'challengeMarks': 350,
      'currentStreak': 7,
      'completedQuizzes': 18,
      'continueLearningLesson': {
        'id': 'les_legacy',
        'title': 'Legacy lesson title',
        'productName': 'AtorvaCare 20mg',
      },
      'lessonProgress': {
        'completedLessons': 2,
        'totalLessons': 4,
      },
      'monthlyChallenge': {
        'id': 'chal_nov_q4',
        'title': 'Cardiovascular Knowledge Blitz',
        'userProgress': {'percentage': 72},
        'totalParticipants': 28,
      },
      'objectionOfTheMonth': {
        'id': 'obj_1',
        'doctorQuote': 'Why switch?',
        'doctorName': 'Dr. Vance',
        'doctorSpecialty': 'Cardiologist',
        'productName': 'Cardura XL',
        'recommendedResponse': 'Highlight 24h stability.',
      },
      'recommendedProduct': {
        'id': 'prod_cardura',
        'name': 'Cardura XL',
        'therapeuticAreaName': 'Hypertension & BPH',
        'description': 'GITS sustained BP control.',
        'boxImageUrl': 'https://cdn.example.com/cardura.png',
      },
      'latestUpdates': [
        {
          'kind': 'material',
          'id': 'mat_9',
          'title': 'AtorvaCare Renal Safety Sub-study',
          'fileUrl': 'https://cdn.example.com/mat_9.pdf',
          'isNewEdition': true,
          'occurredAt': '2026-12-17T09:30:00.000Z',
        },
      ],
      'upcomingQuizzes': [
        {
          'id': 'quiz_1',
          'title': 'Cardio recall sprint',
          'status': 'open',
          'endDate': '2026-12-24T00:00:00.000Z',
          'questionsCount': 5,
          'challengeMarksReward': 25,
        },
      ],
      'upcomingChallenge': {
        'id': 'chal_jan',
        'title': 'January Field Sprint',
        'startDate': '2027-01-01T00:00:00.000Z',
      },
      'recentClinicalMaterials': [
        {
          'id': 'mat_1',
          'title': 'Dosing monograph',
          'productName': 'Cardura XL',
          'createdAt': '2026-12-10T00:00:00.000Z',
        },
      ],
      'homeBanners': [
        {
          'id': 'ban_1',
          'imageUrl': 'https://cdn.example.com/banner.png',
          'title': 'Focus on Cardura XL',
          'buttonLabel': 'Open',
          'placement': 'carousel',
        },
        {
          'id': 'ban_legacy',
          'imageUrl': 'https://cdn.example.com/legacy.png',
          'targetRoute': '/library',
          'placement': 'slot',
        },
      ],
    };

void main() {
  group('Continue Learning (Home contract v2)', () {
    test('the v2 continue_lesson fills the Continue Learning card', () {
      final dto = HomeDashboardDto.fromJson(v2Payload());
      final item = dto.continueLesson!;

      expect(item.id, 'les_cardio_204');
      expect(item.productName, 'AtorvaCare 20mg');
      expect(item.lessonTitle, contains('Statin-Associated'));
      expect(item.completedModules, 4);
      expect(item.totalModules, 10);
      expect(item.estimatedMinutes, 6);
      // No `progress` in the payload: derived from completed / total.
      expect(item.progress, closeTo(0.4, 0.0001));

      final entity = dto.toDomain().resumeItem!;
      expect(entity.id, item.id);
      expect(entity.productName, item.productName);
      expect(entity.lessonTitle, item.lessonTitle);
      expect(entity.completedModules, 4);
      expect(entity.totalModules, 10);
      expect(entity.progress, closeTo(0.4, 0.0001));
    });

    test('an explicit progress wins over the derived one', () {
      final payload = v2Payload();
      (payload['continue_lesson'] as Map)['progress'] = 0.35;

      final item = HomeDashboardDto.fromJson(payload).continueLesson!;
      expect(item.progress, closeTo(0.35, 0.0001));
    });

    test('zero modules does not divide by zero', () {
      final payload = v2Payload();
      payload['continue_lesson'] = {
        'id': 'les_new',
        'product_name': 'AtorvaCare 20mg',
        'lesson_title': 'Not started',
        'completed_modules': 0,
        'total_modules': 0,
      };

      final item = HomeDashboardDto.fromJson(payload).continueLesson!;
      expect(item.progress, 0.0);
      expect(item.totalModules, 0);
    });

    test('the legacy lesson fields still fill the same slot', () {
      final dashboard = HomeDashboardDto.fromJson(legacyPayload()).toDomain();
      final item = dashboard.resumeItem!;

      expect(item.id, 'les_legacy');
      expect(item.productName, 'AtorvaCare 20mg');
      expect(item.lessonTitle, 'Legacy lesson title');
      // lessonProgress supplies the module counts on the old shape.
      expect(item.completedModules, 2);
      expect(item.totalModules, 4);
      expect(item.progress, closeTo(0.5, 0.0001));
    });

    test('no lesson at all leaves Continue Learning empty', () {
      final payload = v2Payload()..remove('continue_lesson');
      final dashboard = HomeDashboardDto.fromJson(payload).toDomain();

      expect(dashboard.continueLesson, isNull);
      expect(dashboard.resumeItem, isNull);
    });

    test('the rich legacy continueLearning object is no longer read', () {
      // Pinned deliberately: the redesign moved Home to `continue_lesson`.
      // If this starts failing, the DTO grew a second source of truth.
      final payload = {
        'challengeMarks': 10,
        'continueLearning': {
          'type': 'material',
          'id': 'mat_42',
          'title': 'Renal safety brochure',
          'fileUrl': 'https://cdn.example.com/mat_42.pdf',
        },
      };

      final dto = HomeDashboardDto.fromJson(payload);
      expect(dto.continueLesson, isNull);
      expect(dto.toDomain().resumeItem, isNull);
    });
  });

  group('Recommended product, challenge and objection', () {
    test('the v2 payload fills all three', () {
      final dashboard = HomeDashboardDto.fromJson(v2Payload()).toDomain();

      expect(dashboard.recommendedProduct?.productName, 'Cardura XL');
      expect(
        dashboard.recommendedProduct?.therapeuticArea,
        'Hypertension & BPH',
      );
      expect(
        dashboard.recommendedProduct?.boxImageUrl,
        'https://cdn.example.com/cardura.png',
      );

      expect(dashboard.challenge.title, 'Cardiovascular Knowledge Blitz');
      expect(dashboard.challenge.progress, closeTo(0.72, 0.0001));
      expect(dashboard.challenge.totalParticipants, 28);

      expect(dashboard.objection.doctorName, 'Dr. Vance');
      expect(dashboard.objection.specialty, 'Cardiologist');
      expect(
        dashboard.objection.responseSummary,
        'Highlight 24h stability.',
      );
    });

    test('the legacy camelCase fields fill the same three', () {
      final dashboard = HomeDashboardDto.fromJson(legacyPayload()).toDomain();

      expect(dashboard.recommendedProduct?.productName, 'Cardura XL');
      // userProgress.percentage 72 -> 0.72
      expect(dashboard.challenge.progress, closeTo(0.72, 0.0001));
      expect(dashboard.objection.doctorQuote, 'Why switch?');
      expect(dashboard.objection.productConcerned, 'Cardura XL');
    });
  });

  group('Materials', () {
    test('a v2 material keeps its badge, file and timestamp', () {
      final materials =
          HomeDashboardDto.fromJson(v2Payload()).toDomain().recentMaterials;
      expect(materials, hasLength(1));

      final m = materials.first;
      expect(m.id, 'mat_9');
      expect(m.title, 'AtorvaCare Renal Safety Sub-study');
      expect(m.badgeType, MaterialBadgeType.newRelease);
      expect(m.fileUrl, 'https://cdn.example.com/mat_9.pdf');
      expect(m.thumbnailUrl, 'https://cdn.example.com/mat_9.png');
      expect(m.updatedAt, DateTime.parse('2026-12-17T09:30:00.000Z'));
    });

    test('no materials is an empty list, not an error', () {
      final payload = v2Payload()..remove('recent_materials');
      expect(
        HomeDashboardDto.fromJson(payload).toDomain().recentMaterials,
        isEmpty,
      );
    });
  });

  group('Stats and banners', () {
    test('stats carry marks, streak and quiz count', () {
      final stats = HomeDashboardDto.fromJson(legacyPayload()).toDomain().stats;
      expect(stats.points, 350);
      expect(stats.streakDays, 7);
      expect(stats.quizzesCompleted, 18);
    });

    test('a carousel banner and a legacy route banner stay distinct', () {
      final banners =
          HomeDashboardDto.fromJson(v2Payload()).toDomain().banners;
      expect(banners, hasLength(2));

      expect(banners.first.isCarousel, isTrue);
      expect(banners.first.title, 'Focus on Cardura XL');
      expect(banners.first.buttonLabel, 'Open');

      expect(banners.last.isCarousel, isFalse);
      expect(banners.last.targetRoute, '/library');
      // parseBanners keeps the image and the route; typed targets are not
      // populated from this shape.
      expect(banners.last.targetType, isNull);
    });

    test('a banner without an image is dropped', () {
      final payload = legacyPayload();
      payload['homeBanners'] = [
        {'id': 'ban_no_image', 'title': 'No image'},
      ];
      expect(HomeDashboardDto.fromJson(payload).toDomain().banners, isEmpty);
    });

    test('banners survive the cache round trip', () {
      final original = HomeDashboardDto.fromJson(v2Payload());
      final cached = HomeDashboardDto.fromJson(original.toJson());

      expect(cached.banners, hasLength(2));
      expect(cached.banners.first.imageUrl, 'https://cdn.example.com/banner.png');
      expect(cached.banners.first.isCarousel, isTrue);
      expect(cached.banners.first.buttonLabel, 'Open');
      expect(cached.banners.last.targetRoute, '/library');
    });
  });

  group('Latest updates and challenges', () {
    test('latest updates keep their kind, file and timestamp', () {
      final payload = v2Payload()
        ..['latest_updates'] = [
          {
            'kind': 'material',
            'id': 'mat_9',
            'title': 'AtorvaCare Phase IV Renal Safety Sub-study',
            'productName': 'AtorvaCare 20mg',
            'fileUrl': 'https://cdn.example.com/mat_9.pdf',
            'mimeType': 'application/pdf',
            'version': 3,
            'isNewEdition': true,
            'occurredAt': '2026-12-17T09:30:00.000Z',
          },
          {
            'kind': 'announcement',
            'id': 'ban_2',
            'title': 'New detailing deck is live',
            'subtitle': 'Updated for Q1',
            'targetType': 'product',
            'targetId': 'prod_cardura',
            'occurredAt': '2026-12-16T08:00:00.000Z',
          },
        ];

      final updates =
          HomeDashboardDto.fromJson(payload).toDomain().latestUpdates;
      expect(updates, hasLength(2));

      final material = updates.first;
      expect(material.kind, HomeUpdateKind.material);
      expect(material.isNewEdition, isTrue);
      expect(material.version, 3);
      expect(material.fileUrl, endsWith('mat_9.pdf'));
      expect(material.occurredAt, DateTime.parse('2026-12-17T09:30:00.000Z'));

      final announcement = updates.last;
      expect(announcement.kind, HomeUpdateKind.announcement);
      expect(announcement.targetType, 'product');
      expect(announcement.targetId, 'prod_cardura');
      expect(announcement.subtitle, 'Updated for Q1');
    });

    test('upcoming quizzes keep their status and metadata', () {
      final payload = v2Payload()
        ..['upcoming_quizzes'] = [
          {
            'id': 'quiz_1',
            'title': 'Cardio recall sprint',
            'status': 'open',
            'startDate': '2026-12-01T00:00:00.000Z',
            'endDate': '2026-12-24T00:00:00.000Z',
            'questionsCount': 5,
            'challengeMarksReward': 25,
            'productName': 'Cardura XL',
          },
          {
            'id': 'quiz_2',
            'title': 'Renal safety refresher',
            'status': 'upcoming',
            'startDate': '2026-12-28T00:00:00.000Z',
            'questionsCount': 4,
            'challengeMarksReward': 15,
          },
        ];

      final quizzes =
          HomeDashboardDto.fromJson(payload).toDomain().upcomingQuizzes;
      expect(quizzes, hasLength(2));
      expect(quizzes.first.status, QuizAvailability.open);
      expect(quizzes.first.questionsCount, 5);
      expect(quizzes.first.challengeMarksReward, 25);
      expect(quizzes.first.endDate, DateTime.parse('2026-12-24T00:00:00.000Z'));
      expect(quizzes.last.status, QuizAvailability.upcoming);
      expect(quizzes.last.startDate, DateTime.parse('2026-12-28T00:00:00.000Z'));
    });

    test('the upcoming challenge parses, and is null when absent', () {
      final payload = v2Payload()
        ..['upcoming_challenge'] = {
          'id': 'chal_jan',
          'title': 'January Field Sprint',
          'startDate': '2027-01-01T00:00:00.000Z',
        };
      final withChallenge = HomeDashboardDto.fromJson(payload).toDomain();
      expect(withChallenge.upcomingChallenge?.title, 'January Field Sprint');
      expect(
        withChallenge.upcomingChallenge?.startDate,
        DateTime.parse('2027-01-01T00:00:00.000Z'),
      );

      final without = HomeDashboardDto.fromJson(
        v2Payload()..remove('upcoming_challenge'),
      ).toDomain();
      expect(without.upcomingChallenge, isNull);
    });

    test('the legacy camelCase keys fill the same three sections', () {
      final dashboard = HomeDashboardDto.fromJson(legacyPayload()).toDomain();
      expect(dashboard.latestUpdates, hasLength(1));
      expect(dashboard.latestUpdates.first.isNewEdition, isTrue);
      expect(dashboard.upcomingQuizzes, hasLength(1));
      expect(dashboard.upcomingQuizzes.first.title, 'Cardio recall sprint');
      expect(dashboard.upcomingChallenge?.title, 'January Field Sprint');
    });

    test('empty or missing lists are empty, not an error', () {
      final payload = v2Payload()
        ..['latest_updates'] = <Map<String, dynamic>>[]
        ..remove('upcoming_quizzes');
      final dashboard = HomeDashboardDto.fromJson(payload).toDomain();
      expect(dashboard.latestUpdates, isEmpty);
      expect(dashboard.upcomingQuizzes, isEmpty);
    });
  });

  group('Latest products', () {
    test('the v2 list keeps its order and its fields', () {
      final products =
          HomeDashboardDto.fromJson(v2Payload()).toDomain().latestProducts;

      expect(products, hasLength(2));
      expect(products.first.productName, 'Rohto Dry Aid');
      expect(products.first.therapeuticArea, 'Ophthalmology (Dry Eye)');
      expect(products.first.boxImageUrl, 'https://cdn.example.com/rohto.png');
      expect(products.last.productName, 'Cardura XL');
    });

    test('the legacy camelCase key fills the same list', () {
      final payload = legacyPayload()
        ..['latestProducts'] = [
          {
            'id': 'prod_rohto',
            'name': 'Rohto Dry Aid',
            'therapeuticAreaName': 'Ophthalmology',
          },
        ];

      final products =
          HomeDashboardDto.fromJson(payload).toDomain().latestProducts;
      expect(products, hasLength(1));
      expect(products.single.productName, 'Rohto Dry Aid');
    });

    test('no list means no products, not an error', () {
      final payload = v2Payload()..remove('latest_products');
      expect(
        HomeDashboardDto.fromJson(payload).toDomain().latestProducts,
        isEmpty,
      );
    });

    test('a row without an id or a name is dropped', () {
      final payload = v2Payload()
        ..['latest_products'] = [
          {'id': 'prod_ok', 'name': 'Cardura XL'},
          {'id': '', 'name': 'No id'},
          {'id': 'prod_nameless'},
        ];

      final products =
          HomeDashboardDto.fromJson(payload).toDomain().latestProducts;
      expect(products.map((p) => p.id), ['prod_ok']);
    });

    test('the shelf survives the cache round trip', () {
      final original = HomeDashboardDto.fromJson(v2Payload());
      final cached = HomeDashboardDto.fromJson(original.toJson());

      expect(cached.latestProducts, hasLength(2));
      expect(cached.latestProducts.first.productName, 'Rohto Dry Aid');
      expect(
        cached.latestProducts.first.boxImageUrl,
        'https://cdn.example.com/rohto.png',
      );
    });
  });

  group('Cache round trip', () {
    test('every field the DTO still carries survives toJson -> fromJson', () {
      final original = HomeDashboardDto.fromJson(v2Payload());
      final cached = HomeDashboardDto.fromJson(original.toJson());

      final a = original.toDomain();
      final b = cached.toDomain();

      expect(b.resumeItem?.id, a.resumeItem?.id);
      expect(b.resumeItem?.productName, a.resumeItem?.productName);
      expect(b.resumeItem?.lessonTitle, a.resumeItem?.lessonTitle);
      expect(b.resumeItem?.completedModules, a.resumeItem?.completedModules);
      expect(b.resumeItem?.totalModules, a.resumeItem?.totalModules);
      expect(b.resumeItem?.progress, closeTo(a.resumeItem!.progress, 0.0001));
      expect(
        b.resumeItem?.estimatedMinutes,
        a.resumeItem?.estimatedMinutes,
      );

      expect(
        b.recommendedProduct?.productName,
        a.recommendedProduct?.productName,
      );
      expect(b.challenge.title, a.challenge.title);
      expect(b.challenge.progress, closeTo(a.challenge.progress, 0.0001));
      expect(b.objection.doctorName, a.objection.doctorName);

      expect(b.recentMaterials.length, a.recentMaterials.length);
      expect(b.recentMaterials.first.fileUrl, a.recentMaterials.first.fileUrl);
      expect(b.recentMaterials.first.badgeType, a.recentMaterials.first.badgeType);

      expect(b.stats.points, a.stats.points);
      expect(b.stats.streakDays, a.stats.streakDays);
      expect(b.unreadNotificationCount, a.unreadNotificationCount);

      expect(b.banners.length, a.banners.length);
      expect(b.banners.first.imageUrl, a.banners.first.imageUrl);
      expect(b.banners.first.placement, a.banners.first.placement);
      expect(b.banners.last.targetRoute, a.banners.last.targetRoute);

      expect(b.latestUpdates.length, a.latestUpdates.length);
      expect(b.latestUpdates.first.title, a.latestUpdates.first.title);
      expect(
        b.latestUpdates.first.occurredAt,
        a.latestUpdates.first.occurredAt,
      );
      expect(b.upcomingQuizzes.length, a.upcomingQuizzes.length);
      expect(b.upcomingQuizzes.first.status, a.upcomingQuizzes.first.status);
      expect(b.upcomingChallenge?.title, a.upcomingChallenge?.title);
    });
  });
}
