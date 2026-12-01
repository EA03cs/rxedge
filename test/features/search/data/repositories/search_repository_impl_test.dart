import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rxedge/core/storage/local_cache_service.dart';
import 'package:rxedge/features/search/data/repositories/search_repository_impl.dart';

class MockLocalCacheService extends Mock implements LocalCacheService {}

void main() {
  late MockLocalCacheService mockCache;
  late SearchRepositoryImpl repository;

  setUp(() {
    mockCache = MockLocalCacheService();
    repository = SearchRepositoryImpl(cacheService: mockCache);
  });

  group('SearchRepositoryImpl Tests', () {
    test('search returns empty map when no live data sources are available', () async {
      final result = await repository.search('Rohto');

      expect(result.isSuccess, isTrue);
      result.when(
        success: (map) => expect(map.isEmpty, isTrue),
        failure: (_) => fail('Expected empty success map'),
      );
    });

    test('search returns empty map when query has no matches', () async {
      final result = await repository.search('xyznonexistentquery');

      expect(result.isSuccess, isTrue);
      result.when(
        success: (map) => expect(map.isEmpty, isTrue),
        failure: (_) => fail('Expected empty success map'),
      );
    });

    test('recent searches CRUD operations update cache', () async {
      when(() => mockCache.get<List<String>>('rxedge_recent_searches'))
          .thenReturn(['Rohto Dry Aid', 'Dosing']);
      when(() => mockCache.put<List<String>>('rxedge_recent_searches', any()))
          .thenAnswer((_) {});

      final recents = await repository.getRecentSearches();
      expect(recents.isSuccess, isTrue);

      await repository.addRecentSearch('Rohto Cool');
      verify(() => mockCache.put<List<String>>('rxedge_recent_searches', any())).called(1);

      await repository.clearRecentSearches();
      verify(() => mockCache.put<List<String>>('rxedge_recent_searches', [])).called(1);
    });
  });
}
