import 'package:flutter_test/flutter_test.dart';
import 'package:rxedge/features/home/data/models/home_dashboard_dto.dart';
import 'package:rxedge/features/home/domain/entities/home_dashboard_entity.dart';

/// Payload shaped exactly like `GET /api/v1/dashboard/home` on backend main
/// after phase 1 (see MostafaMnesey/rxedge docs/home-contract.md).
Map<String, dynamic> backendPayload() => {
      'challengeMarks': 350,
      'currentStreak': 7,
      'completedQuizzes': 18,
      'continueLearningLesson': {
        'id': 'les_legacy',
        'title': 'Legacy lesson title',
        'productName': 'AtorvaCare 20mg',
      },
      'continueLearning': {
        'type': 'lesson',
        'source': 'last_opened',
        'id': 'les_cardio_204',
        'title': 'Managing Statin-Associated Muscle Symptoms (SAMS)',
        'summary': 'Recognise and manage SAMS in daily practice.',
        'imageUrl': 'https://cdn.example.com/packshot.png',
        'productId': 'prod_atorva',
        'productName': 'AtorvaCare 20mg',
        'pointsReward': 50,
        'estimatedMinutes': 6,
        'isCompleted': false,
        'completedAt': null,
        'lastOpenedAt': '2026-12-18T18:00:00.000Z',
        'progress': {
          'completedLessons': 4,
          'totalLessons': 10,
          'progressPercentage': 40,
        },
        'targetScreen': 'lesson',
      },
      'latestUpdates': [
        {
          'kind': 'material',
          'id': 'mat_9',
          'title': 'AtorvaCare Renal Safety Sub-study',
          'productName': 'AtorvaCare 20mg',
          'materialType': 'brochure',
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
          'imageUrl': 'https://cdn.example.com/ann.png',
          'targetType': 'product',
          'targetId': 'prod_cardura',
          'occurredAt': '2026-12-16T08:00:00.000Z',
        },
      ],
      'upcomingQuizzes': [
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
      ],
      'upcomingChallenge': {
        'id': 'chal_jan',
        'title': 'January Field Sprint',
        'startDate': '2027-01-01T00:00:00.000Z',
        'endDate': '2027-01-31T00:00:00.000Z',
      },
      'monthlyChallenge': {
        'id': 'chal_nov_q4',
        'title': 'Cardiovascular Knowledge Blitz',
        'endDate': '2026-12-22T00:00:00.000Z',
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
          'targetType': 'product',
          'targetId': 'prod_cardura',
          'product': {
            'id': 'prod_cardura',
            'brandCode': 'CDX',
            'name': 'Cardura XL',
            'boxImageUrl': 'https://cdn.example.com/cardura.png',
          },
        },
        {
          'id': 'ban_legacy',
          'imageUrl': 'https://cdn.example.com/legacy.png',
          'targetRoute': '/library',
          'placement': 'carousel',
        },
      ],
    };

void main() {
  group('Continue Learning (Home contract v2)', () {
    test('parses a last-opened lesson with nested progress', () {
      final dto = HomeDashboardDto.fromJson(backendPayload());
      final item = dto.continueLearning!;
      final entity = dto.toDomain().resumeItem!;

      expect(item.type, ContinueLearningType.lesson);
      expect(item.source, ContinueLearningSource.lastOpened);
      expect(item.id, 'les_cardio_204');
      expect(item.lessonTitle, contains('Statin-Associated'));
      expect(item.productName, 'AtorvaCare 20mg');
      expect(item.completedModules, 4);
      expect(item.totalModules, 10);
      expect(item.progress, closeTo(0.4, 0.0001));
      expect(item.estimatedMinutes, 6);
      expect(item.pointsReward, 50);
      expect(item.imageUrl, 'https://cdn.example.com/packshot.png');
      expect(item.lastOpenedAt, DateTime.parse('2026-12-18T18:00:00.000Z'));

      expect(entity.isLesson, isTrue);
      expect(entity.isLastOpened, isTrue);
    });

    test('parses a last-opened material, including the file and edition', () {
      final payload = backendPayload();
      payload['continueLearning'] = {
        'type': 'material',
        'source': 'last_opened',
        'id': 'mat_42',
        'title': 'Renal safety brochure',
        'description': 'Two-page brochure for GP conversations.',
        'materialType': 'brochure',
        'fileUrl': 'https://cdn.example.com/mat_42.pdf',
        'thumbnailUrl': 'https://cdn.example.com/mat_42.png',
        'mimeType': 'application/pdf',
        'version': 2,
        'isNewEdition': true,
        'productName': 'AtorvaCare 20mg',
        'lastOpenedAt': '2026-12-18T19:00:00.000Z',
        'targetScreen': 'material',
      };

      final entity = HomeDashboardDto.fromJson(payload).toDomain().resumeItem!;
      expect(entity.isMaterial, isTrue);
      expect(entity.id, 'mat_42');
      expect(entity.itemTitle, 'Renal safety brochure');
      expect(entity.fileUrl, 'https://cdn.example.com/mat_42.pdf');
      expect(entity.imageUrl, 'https://cdn.example.com/mat_42.png');
      expect(entity.mimeType, 'application/pdf');
      expect(entity.version, 2);
      expect(entity.isNewEdition, isTrue);
      expect(entity.progress, 0);
    });

    test('an older backend without continueLearning still fills the card', () {
      final payload = backendPayload()
        ..remove('continueLearning')
        ..['lessonProgress'] = {
          'completedLessons': 2,
          'totalLessons': 4,
          'completedCount': 2,
          'totalCount': 4,
        };

      final dashboard = HomeDashboardDto.fromJson(payload).toDomain();
      // Legacy field keeps its old shape and meaning.
      expect(dashboard.continueLesson?.id, 'les_legacy');
      expect(dashboard.continueLesson?.completedModules, 2);
      // The card gets the same lesson, labelled as the fallback.
      expect(dashboard.resumeItem?.id, 'les_legacy');
      expect(
        dashboard.resumeItem?.source,
        ContinueLearningSource.nextIncomplete,
      );
      expect(dashboard.resumeItem?.isLastOpened, isFalse);
    });

    test('no lessons at all leaves Continue Learning empty', () {
      final payload = backendPayload()
        ..remove('continueLearning')
        ..remove('continueLearningLesson');

      final dashboard = HomeDashboardDto.fromJson(payload).toDomain();
      expect(dashboard.resumeItem, isNull);
    });
  });

  group('Latest updates', () {
    test('keeps material and announcement rows in order with their fields', () {
      final updates =
          HomeDashboardDto.fromJson(backendPayload()).toDomain().latestUpdates;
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

    test('missing latestUpdates is an empty list, not an error', () {
      final payload = backendPayload()..remove('latestUpdates');
      expect(HomeDashboardDto.fromJson(payload).toDomain().latestUpdates, isEmpty);
    });
  });

  group('Challenges and quizzes', () {
    test('parses open then upcoming quizzes with their metadata', () {
      final quizzes =
          HomeDashboardDto.fromJson(backendPayload()).toDomain().upcomingQuizzes;
      expect(quizzes, hasLength(2));
      expect(quizzes.first.status, QuizAvailability.open);
      expect(quizzes.first.questionsCount, 5);
      expect(quizzes.first.challengeMarksReward, 25);
      expect(quizzes.first.endDate, DateTime.parse('2026-12-24T00:00:00.000Z'));
      expect(quizzes.last.status, QuizAvailability.upcoming);
      expect(quizzes.last.startDate, DateTime.parse('2026-12-28T00:00:00.000Z'));
    });

    test('parses the upcoming challenge and tolerates its absence', () {
      final withChallenge = HomeDashboardDto.fromJson(backendPayload()).toDomain();
      expect(withChallenge.upcomingChallenge?.title, 'January Field Sprint');
      expect(
        withChallenge.upcomingChallenge?.startDate,
        DateTime.parse('2027-01-01T00:00:00.000Z'),
      );

      final without = backendPayload()..remove('upcomingChallenge');
      expect(HomeDashboardDto.fromJson(without).toDomain().upcomingChallenge, isNull);
    });
  });

  group('Banners', () {
    test('a product banner carries its typed target and product summary', () {
      final banners =
          HomeDashboardDto.fromJson(backendPayload()).toDomain().banners;
      final product = banners.first;
      expect(product.hasTypedTarget, isTrue);
      expect(product.targetType, 'product');
      expect(product.targetId, 'prod_cardura');
      expect(product.productName, 'Cardura XL');
      expect(product.productBoxImageUrl, 'https://cdn.example.com/cardura.png');
      expect(product.isCarousel, isTrue);
    });

    test('a legacy route banner is unchanged', () {
      final banners =
          HomeDashboardDto.fromJson(backendPayload()).toDomain().banners;
      final legacy = banners.last;
      expect(legacy.hasTypedTarget, isFalse);
      expect(legacy.targetRoute, '/library');
      expect(legacy.targetType, isNull);
    });
  });

  group('Cache round trip', () {
    test('every Home field survives toJson -> fromJson', () {
      final original = HomeDashboardDto.fromJson(backendPayload());
      final cached = HomeDashboardDto.fromJson(original.toJson());

      final a = original.toDomain();
      final b = cached.toDomain();

      expect(b.resumeItem?.id, a.resumeItem?.id);
      expect(b.resumeItem?.type, a.resumeItem?.type);
      expect(b.resumeItem?.source, a.resumeItem?.source);
      expect(b.resumeItem?.completedModules, a.resumeItem?.completedModules);
      expect(b.resumeItem?.totalModules, a.resumeItem?.totalModules);
      expect(b.latestUpdates.length, a.latestUpdates.length);
      expect(b.latestUpdates.first.isNewEdition, isTrue);
      expect(b.latestUpdates.first.fileUrl, a.latestUpdates.first.fileUrl);
      expect(b.latestUpdates.last.targetId, a.latestUpdates.last.targetId);
      expect(b.upcomingQuizzes.length, a.upcomingQuizzes.length);
      expect(b.upcomingQuizzes.last.status, QuizAvailability.upcoming);
      expect(b.upcomingChallenge?.title, a.upcomingChallenge?.title);
      expect(b.banners.length, a.banners.length);
      expect(b.banners.first.targetId, a.banners.first.targetId);
      expect(b.banners.last.targetRoute, a.banners.last.targetRoute);
      expect(b.stats.points, a.stats.points);
    });

    test('a material continue item survives the cache round trip', () {
      final payload = backendPayload();
      payload['continueLearning'] = {
        'type': 'material',
        'source': 'last_opened',
        'id': 'mat_42',
        'title': 'Renal safety brochure',
        'fileUrl': 'https://cdn.example.com/mat_42.pdf',
        'mimeType': 'application/pdf',
        'version': 2,
        'isNewEdition': true,
        'lastOpenedAt': '2026-12-18T19:00:00.000Z',
      };
      final original = HomeDashboardDto.fromJson(payload);
      final cached = HomeDashboardDto.fromJson(original.toJson());
      final item = cached.toDomain().resumeItem!;

      expect(item.isMaterial, isTrue);
      expect(item.id, 'mat_42');
      expect(item.fileUrl, 'https://cdn.example.com/mat_42.pdf');
      expect(item.mimeType, 'application/pdf');
      expect(item.version, 2);
      expect(item.isNewEdition, isTrue);
      expect(item.lastOpenedAt, DateTime.parse('2026-12-18T19:00:00.000Z'));
    });
  });
}
