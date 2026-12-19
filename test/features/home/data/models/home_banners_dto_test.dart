import 'package:flutter_test/flutter_test.dart';
import 'package:rxedge/features/home/data/models/home_dashboard_dto.dart';
import 'package:rxedge/features/home/domain/entities/home_dashboard_entity.dart';
import 'package:rxedge/features/learn/data/models/learning_dto.dart';

void main() {
  test('parseBanners is null-safe before the backend migration', () {
    expect(HomeDashboardDto.parseBanners(null), isEmpty);
    expect(HomeDashboardDto.parseBanners('x'), isEmpty);
    expect(HomeDashboardDto.parseBanners([{'imageUrl': ''}]), isEmpty);
  });

  test('parseBanners reads backend banners', () {
    final b = HomeDashboardDto.parseBanners([
      {'imageUrl': 'https://x/y.png', 'title': 'T', 'targetRoute': '/learn'},
    ]);
    expect(b.single.imageUrl, 'https://x/y.png');
    expect(b.single.title, 'T');
    expect(b.single.targetRoute, '/learn');
  });

  test('parseBanners reads optional subtitle, buttonLabel and placement', () {
    final b = HomeDashboardDto.parseBanners([
      {
        'imageUrl': 'https://x/y.png',
        'title': 'T',
        'subtitle': 'S',
        'buttonLabel': 'Go',
        'placement': 'carousel',
      },
      {'imageUrl': 'https://x/z.png'},
    ]);
    expect(b[0].subtitle, 'S');
    expect(b[0].buttonLabel, 'Go');
    expect(b[0].isCarousel, isTrue);
    expect(b[1].subtitle, isNull);
    expect(b[1].buttonLabel, isNull);
    expect(b[1].isCarousel, isFalse);
  });

  test('product DTO reads optional kind/brandColor/videoUrl, null when absent',
      () {
    final withAll = ProductLearningDto.fromJson({
      'id': '1',
      'name': 'A',
      'kind': 'drops',
      'brandColor': '#005CA8',
      'videoUrl': 'https://v/1.mp4',
    });
    expect(withAll.kind, 'drops');
    expect(withAll.brandColor, '#005CA8');
    expect(withAll.toDomain().videoUrl, 'https://v/1.mp4');
    final none = ProductLearningDto.fromJson({'id': '1', 'name': 'A'});
    expect(none.kind, isNull);
    expect(none.brandColor, isNull);
    expect(none.videoUrl, isNull);
  });

  test('HomeDashboardDto cache toJson/fromJson preserves home banners', () {
    const dto = HomeDashboardDto(
      challenge: MonthlyChallengeDto(
        id: 'ch1',
        title: 'Challenge',
        daysLeft: 3,
        progress: 0.5,
        currentRank: 1,
        totalParticipants: 10,
      ),
      objection: DoctorObjectionDto(
        id: 'obj1',
        doctorQuote: 'Quote',
        doctorName: 'Dr',
        specialty: 'Eye',
        productConcerned: 'Rohto',
        responseSummary: 'Resp',
      ),
      recentMaterials: [],
      stats: RepStatsDto(points: 10, streakDays: 1, quizzesCompleted: 1),
      banners: [
        HomeBannerEntity(
          imageUrl: 'https://x/banner.png',
          title: 'Active Campaign',
          subtitle: 'Check details',
          buttonLabel: 'Explore',
          targetRoute: '/library',
          placement: 'carousel',
        ),
      ],
    );

    final decoded = HomeDashboardDto.fromJson(dto.toJson());
    expect(decoded.banners.length, 1);
    expect(decoded.banners.single.imageUrl, 'https://x/banner.png');
    expect(decoded.banners.single.title, 'Active Campaign');
    expect(decoded.banners.single.placement, 'carousel');
    expect(decoded.banners.single.isCarousel, isTrue);
  });
}
