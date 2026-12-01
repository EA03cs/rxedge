import 'package:flutter_test/flutter_test.dart';
import 'package:rxedge/features/home/data/models/home_dashboard_dto.dart';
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
}
