import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rxedge/core/network/url_resolver.dart';
import 'package:rxedge/core/storage/local_cache_service.dart';
import 'package:rxedge/features/home/data/models/home_dashboard_dto.dart';
import 'package:rxedge/features/search/data/repositories/search_repository_impl.dart';
import 'package:rxedge/features/search/domain/entities/search_entities.dart';

class MockLocalCacheService extends Mock implements LocalCacheService {}

class _FakeAdapter implements HttpClientAdapter {
  RequestOptions? last;
  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<List<int>>? body,
      Future<void>? cancel) async {
    last = options;
    // Shape captured from GET /api/v1/search?q=rohto on the live API.
    final payload = {
      'success': true,
      'message': 'SEARCH_SUCCESS',
      'data': {
        'query': 'rohto',
        'total': 3,
        'products': [
          {
            'id': 'p1',
            'name': 'Rohto Aqua',
            'keyMessage': 'Eye strain from screens',
            'therapeuticAreaName': 'Ophthalmology',
          }
        ],
        'lessons': [
          {'id': 'l1', 'productId': 'p1', 'title': 'Dry eye', 'summary': 'S', 'productName': 'Rohto Aqua'}
        ],
        'materials': [
          {'id': 'm1', 'title': 'Leaflet', 'description': 'D', 'productName': 'Rohto Aqua'}
        ],
        'competitors': <Object>[],
      },
    };
    return ResponseBody.fromString(jsonEncode(payload), 200,
        headers: {Headers.contentTypeHeader: ['application/json']});
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('search calls GET /search?q= and maps the live payload', () async {
    final adapter = _FakeAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'))
      ..httpClientAdapter = adapter;
    final repo =
        SearchRepositoryImpl(dio: dio, cacheService: MockLocalCacheService());
    final result = await repo.search('rohto');
    expect(adapter.last?.path, '/search');
    expect(adapter.last?.queryParameters['q'], 'rohto');
    final grouped = result.when(success: (g) => g, failure: (_) => null)!;
    expect(grouped[SearchResultCategory.lesson]!.length, 2); // product + lesson
    expect(grouped[SearchResultCategory.lesson]!.last.targetId, 'l1');
    expect(grouped[SearchResultCategory.libraryFile]!.single.title, 'Leaflet');
  });

  test('dashboard banner with a relative uploaded image resolves to the API origin', () {
    // Shape captured from GET /dashboard/home (homeBanners) on the live API.
    final banners = HomeDashboardDto.parseBanners([
      {
        'id': 'b1',
        'imageUrl': '/uploads/banners/x.png',
        'title': 'T',
        'subtitle': null,
        'buttonLabel': null,
        'placement': 'carousel',
        'targetRoute': null,
        'orderIndex': 0,
      }
    ]);
    expect(banners.single.isCarousel, isTrue);
    final url = UrlResolver.resolve(banners.single.imageUrl,
        apiBaseUrl: 'https://rxedge.agro-plus.net/api/v1');
    expect(url, 'https://rxedge.agro-plus.net/uploads/banners/x.png');
  });
}
