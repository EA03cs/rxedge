// ignore_for_file: unused_field
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/error/exception_mapper.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/storage/local_cache_service.dart';
import '../../../../core/utils/result.dart';
import '../../../challenges/data/repositories/challenges_repository_impl.dart';
import '../../../challenges/domain/repositories/challenges_repository.dart';
import '../../../learn/data/repositories/learn_repository_impl.dart';
import '../../../learn/domain/repositories/learn_repository.dart';
import '../../../library/data/repositories/library_repository_impl.dart';
import '../../../library/domain/repositories/library_repository.dart';
import '../../domain/entities/search_entities.dart';
import '../../domain/repositories/search_repository.dart';

class SearchRepositoryImpl implements SearchRepository {
  final Dio? _dio;
  final LocalCacheService _cacheService;
  final LearnRepository? _learnRepository;
  final LibraryRepository? _libraryRepository;
  final ChallengesRepository? _challengesRepository;
  CancelToken? _inflight;
  static const String _recentSearchesKey = 'rxedge_recent_searches';

  SearchRepositoryImpl({
    Dio? dio,
    required LocalCacheService cacheService,
    LearnRepository? learnRepository,
    LibraryRepository? libraryRepository,
    ChallengesRepository? challengesRepository,
  })  : _dio = dio,
        _cacheService = cacheService,
        _learnRepository = learnRepository,
        _libraryRepository = libraryRepository,
        _challengesRepository = challengesRepository;


  @override
  Future<Result<Map<SearchResultCategory, List<SearchResultItemEntity>>>> search(String query) async {
    final trimmedQuery = query.trim();
    final cleanQuery = trimmedQuery.toLowerCase();
    if (cleanQuery.isEmpty) {
      return const Result.success({});
    }

    if (_dio != null) {
      try {
        // Cancel any stale in-flight search before starting a new one.
        _inflight?.cancel();
        final token = _inflight = CancelToken();
        final response = await _dio.get<dynamic>(
          ApiEndpoints.search,
          queryParameters: {'q': trimmedQuery},
          cancelToken: token,
        );
        final payload = ApiResponseParser.unwrapMap(response.data);
        final grouped = _mapServerSearchPayload(payload);
        if (grouped.isNotEmpty) {
          return Result.success(grouped);
        }
      } on DioException catch (e, st) {
        // A newer query cancelled this one: drop it silently.
        if (e.type == DioExceptionType.cancel) {
          return const Result.success({});
        }
        // Never report a transport failure as "no results": the rep would
        // believe the library is empty when the phone is simply offline.
        final mapped = ExceptionMapper.map(e, st);
        if (mapped is NetworkFailure) {
          return const Result.failure(
            NetworkFailure(
              debugMessage:
                  'You are offline. Check your connection and search again.',
            ),
          );
        }
        return Result.failure(mapped);
      } catch (e, st) {
        return Result.failure(ExceptionMapper.map(e, st));
      }
    }

    // Server-driven only: no local aggregation fallback.
    return const Result.success({});
  }

  Map<SearchResultCategory, List<SearchResultItemEntity>> _mapServerSearchPayload(
    Map<String, dynamic> payload,
  ) {
    final grouped = <SearchResultCategory, List<SearchResultItemEntity>>{};

    void addItem(SearchResultItemEntity item) {
      grouped.putIfAbsent(item.category, () => []).add(item);
    }

    final products = (payload['products'] as List<dynamic>? ?? const []);
    for (final raw in products.whereType<Map<dynamic, dynamic>>()) {
      final map = Map<String, dynamic>.from(raw);
      final id = map['id']?.toString() ?? '';
      if (id.isEmpty) continue;
      addItem(
        SearchResultItemEntity(
          id: 'prod_$id',
          category: SearchResultCategory.lesson,
          title: map['name']?.toString() ?? '',
          subtitle: map['keyMessage']?.toString() ?? map['description']?.toString() ?? '',
          badgeText: map['therapeuticAreaName']?.toString() ??
              map['therapeuticArea']?.toString() ??
              '',
          targetRoute: '/learn/product',
          targetId: id,
        ),
      );
    }

    final lessons = (payload['lessons'] as List<dynamic>? ?? const []);
    for (final raw in lessons.whereType<Map<dynamic, dynamic>>()) {
      final map = Map<String, dynamic>.from(raw);
      final id = map['id']?.toString() ?? '';
      if (id.isEmpty) continue;
      addItem(
        SearchResultItemEntity(
          id: 'lesson_$id',
          category: SearchResultCategory.lesson,
          title: map['title']?.toString() ?? '',
          subtitle: map['summary']?.toString() ?? '',
          badgeText: map['productName']?.toString() ?? '',
          targetRoute: '/learn/lesson',
          targetId: map['productId']?.toString() ?? id,
        ),
      );
    }

    final materials = (payload['materials'] as List<dynamic>? ?? const []);
    for (final raw in materials.whereType<Map<dynamic, dynamic>>()) {
      final map = Map<String, dynamic>.from(raw);
      final id = map['id']?.toString() ?? '';
      if (id.isEmpty) continue;
      addItem(
        SearchResultItemEntity(
          id: 'mat_$id',
          category: SearchResultCategory.libraryFile,
          title: map['title']?.toString() ?? '',
          subtitle: map['description']?.toString() ?? '',
          badgeText: map['productName']?.toString() ?? map['type']?.toString() ?? '',
          targetRoute: '/library',
          targetId: id,
        ),
      );
    }

    final competitors = (payload['competitors'] as List<dynamic>? ?? const []);
    for (final raw in competitors.whereType<Map<dynamic, dynamic>>()) {
      final map = Map<String, dynamic>.from(raw);
      final id = map['id']?.toString() ?? '';
      if (id.isEmpty) continue;
      final claims = map['claims']?.toString() ?? '';
      final responseText = map['recommendedResponse']?.toString() ?? '';
      addItem(
        SearchResultItemEntity(
          id: 'comp_$id',
          category: SearchResultCategory.objection,
          title: map['name']?.toString() ?? '',
          subtitle: [claims, responseText].where((s) => s.isNotEmpty).join(' • '),
          badgeText: map['productName']?.toString() ?? map['activeIngredient']?.toString() ?? '',
          targetRoute: '/challenges',
          targetId: map['productId']?.toString() ?? id,
        ),
      );
    }

    return grouped;
  }

  @override
  Future<Result<List<String>>> getRecentSearches() async {
    final list = _cacheService.get<List<String>>(_recentSearchesKey) ??
        const <String>[];
    return Result.success(list);
  }

  @override
  Future<Result<void>> addRecentSearch(String query) async {
    final clean = query.trim();
    if (clean.isEmpty) return const Result.success(null);

    final current = _cacheService.get<List<String>>(_recentSearchesKey) ??
        const <String>[];

    final updated = List<String>.from(current);
    updated.remove(clean);
    updated.insert(0, clean);
    if (updated.length > 8) {
      updated.removeLast();
    }
    _cacheService.put<List<String>>(_recentSearchesKey, updated);
    return const Result.success(null);
  }

  @override
  Future<Result<void>> removeRecentSearch(String query) async {
    final current = _cacheService.get<List<String>>(_recentSearchesKey) ?? [];
    final updated = List<String>.from(current)..remove(query);
    _cacheService.put<List<String>>(_recentSearchesKey, updated);
    return const Result.success(null);
  }

  @override
  Future<Result<void>> clearRecentSearches() async {
    _cacheService.put<List<String>>(_recentSearchesKey, []);
    return const Result.success(null);
  }
}

/// Riverpod Providers for Search
final searchRepositoryProvider = Provider<SearchRepository>((ref) {
  final dio = ref.watch(dioClientProvider);
  final cache = ref.watch(localCacheServiceProvider);
  final learnRepo = ref.watch(learnRepositoryProvider);
  final libraryRepo = ref.watch(libraryRepositoryProvider);
  final challengesRepo = ref.watch(challengesRepositoryProvider);
  return SearchRepositoryImpl(
    dio: dio,
    cacheService: cache,
    learnRepository: learnRepo,
    libraryRepository: libraryRepo,
    challengesRepository: challengesRepo,
  );
});
