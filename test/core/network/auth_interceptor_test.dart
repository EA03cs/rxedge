import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rxedge/core/config/app_constants.dart';
import 'package:rxedge/core/network/interceptors/auth_interceptor.dart';
import 'package:rxedge/core/storage/secure_storage_service.dart';

/// Fake server: protected paths accept only the "fresh" access token, the
/// refresh path accepts only the current refresh token and rotates both.
class _FakeServer implements HttpClientAdapter {
  int refreshCalls = 0;
  bool loseReply = false;
  String? committedId;
  int? refreshError;
  int? replayError;
  bool offline = false;
  RequestOptions? replay;
  Future<void> Function()? duringRefresh;
  bool refreshAccepted = true;
  String validAccess = 'access-old-valid';

  ResponseBody _json(Map<String, dynamic> body, int status) =>
      ResponseBody.fromString(
        jsonEncode(body),
        status,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 5));
    if (options.path.endsWith('/auth/refresh')) {
      refreshCalls++;
      if (loseReply) {
        final id = options.data['requestId'] as String;
        if (committedId == null) {
          committedId = id;
          throw DioException(
            requestOptions: options,
            type: DioExceptionType.receiveTimeout,
          );
        }
        if (committedId != id) return _json({}, 401);
      }
      await duringRefresh?.call();
      if (offline) {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        );
      }
      if (refreshError != null) return _json({}, refreshError!);
      if (!refreshAccepted) {
        return _json({
          'success': false,
          'message': 'Invalid refresh token',
        }, 401);
      }
      validAccess = 'access-new-$refreshCalls';
      return _json({
        'success': true,
        'data': {
          'accessToken': validAccess,
          'refreshToken': 'refresh-new-$refreshCalls',
        },
      }, 200);
    }
    if (options.path.endsWith('/auth/login')) {
      return _json({
        'success': false,
        'message': 'Invalid email or password',
      }, 401);
    }
    final auth = options.headers['Authorization']?.toString();
    if (auth == 'Bearer $validAccess') {
      replay = options;
      if (replayError != null) return _json({}, replayError!);
      return _json({
        'success': true,
        'data': {'path': options.path},
      }, 200);
    }
    return _json({'success': false, 'message': 'Unauthorized'}, 401);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeServer server;
  late SecureStorageService storage;
  late int expiredCalls;
  late Dio dio;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({
      AppConstants.keyAuthToken: 'access-expired',
      AppConstants.keyRefreshToken: 'refresh-old',
    });
    storage = const SecureStorageService();
    server = _FakeServer();
    expiredCalls = 0;
    final refreshDio = Dio(BaseOptions(baseUrl: 'https://api.test'))
      ..httpClientAdapter = server;
    dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
      ..httpClientAdapter = server;
    dio.interceptors.add(
      AuthInterceptor(
        storage,
        refreshBaseUrl: 'https://api.test',
        refreshDio: refreshDio,
        onSessionExpired: () => expiredCalls++,
      ),
    );
  });

  test(
    'lost refresh response recovers with the same request ID after restart',
    () async {
      server.loseReply = true;
      await expectLater(dio.get<dynamic>('/a'), throwsA(isA<DioException>()));
      expect(server.committedId, isNotEmpty);
      expect(
        await storage.read(AppConstants.keyRefreshRequestId),
        server.committedId,
      );
      final client = Dio(BaseOptions(baseUrl: 'https://api.test'))
        ..httpClientAdapter = server;
      dio.interceptors.clear();
      dio.interceptors.add(AuthInterceptor(storage, refreshDio: client));
      expect((await dio.get<dynamic>('/a')).statusCode, 200);
      expect(server.refreshCalls, 2);
      expect(await storage.read(AppConstants.keyRefreshRequestId), isNull);
      expect(await storage.read(AppConstants.keyRefreshToken), 'refresh-new-2');
    },
  );

  test('stale account queue cannot send using a new login', () async {
    await expectLater(
      dio.post<dynamic>(
        '/feedback',
        options: Options(headers: {'X-Sync-Account': 'old-user'}),
      ),
      throwsA(
        isA<DioException>().having(
          (e) => e.type,
          'type',
          DioExceptionType.cancel,
        ),
      ),
    );
    expect(server.refreshCalls, 0);
    expect(server.replay, isNull);
  });

  test(
    'expired access token is refreshed and the request is replayed',
    () async {
      final res = await dio.get<dynamic>('/learn/products');
      expect(res.statusCode, 200);
      expect(server.refreshCalls, 1);
      expect(await storage.read(AppConstants.keyAuthToken), 'access-new-1');
      expect(await storage.read(AppConstants.keyRefreshToken), 'refresh-new-1');
      expect(expiredCalls, 0);
    },
  );

  test('three parallel expired requests trigger exactly one refresh', () async {
    final results = await Future.wait([
      dio.get<dynamic>('/a'),
      dio.get<dynamic>('/b'),
      dio.get<dynamic>('/c'),
    ]);
    expect(results.map((r) => r.statusCode), [200, 200, 200]);
    expect(server.refreshCalls, 1);
    expect(expiredCalls, 0);
  });

  test(
    'rejected refresh token clears the session and signs the user out',
    () async {
      server.refreshAccepted = false;
      await expectLater(
        dio.get<dynamic>('/learn/products'),
        throwsA(
          isA<DioException>().having(
            (e) => e.response?.statusCode,
            'status',
            401,
          ),
        ),
      );
      expect(await storage.read(AppConstants.keyAuthToken), isNull);
      expect(await storage.read(AppConstants.keyRefreshToken), isNull);
      expect(expiredCalls, 1);
    },
  );

  test(
    'no refresh token stored: session is cleared without calling refresh',
    () async {
      await storage.delete(AppConstants.keyRefreshToken);
      await expectLater(
        dio.get<dynamic>('/learn/products'),
        throwsA(isA<DioException>()),
      );
      expect(server.refreshCalls, 0);
      expect(await storage.read(AppConstants.keyAuthToken), isNull);
      expect(expiredCalls, 1);
    },
  );

  test(
    'temporary errors keep the session and a subsequent request can recover',
    () async {
      for (final status in [429, 503, null]) {
        server.refreshError = status;
        server.offline = status == null;
        await expectLater(dio.get<dynamic>('/a'), throwsA(isA<DioException>()));
        expect(await storage.read(AppConstants.keyRefreshToken), 'refresh-old');
        expect(expiredCalls, 0);
      }
      server.offline = false;
      expect((await dio.get<dynamic>('/a')).statusCode, 200);
    },
  );

  test(
    'a failed replay preserves the new session and returns the real error',
    () async {
      server.replayError = 500;
      await expectLater(
        dio.get<dynamic>('/a'),
        throwsA(
          isA<DioException>().having(
            (e) => e.response?.statusCode,
            'status',
            500,
          ),
        ),
      );
      expect(await storage.read(AppConstants.keyRefreshToken), 'refresh-new-1');
      expect(expiredCalls, 0);
    },
  );

  test(
    '401 from an external source does not trigger refresh or replay',
    () async {
      await expectLater(
        dio.get<dynamic>('https://files.test/document'),
        throwsA(isA<DioException>()),
      );
      expect(server.refreshCalls, 0);
      expect(server.replay, isNull);
      expect(expiredCalls, 0);
    },
  );

  test(
    'logout revokes the replacement token when its access token expired',
    () async {
      await dio.post<dynamic>(
        '/auth/logout',
        data: {'refreshToken': 'refresh-old'},
      );
      expect(server.replay?.data, {'refreshToken': 'refresh-new-1'});
    },
  );

  test('an upload can be replayed after rotation', () async {
    final form = FormData.fromMap({
      'file': MultipartFile.fromBytes([1, 2, 3], filename: 'test.txt'),
    });
    await dio.post<dynamic>('/upload', data: form);
    expect(server.replay?.data, isA<FormData>());
    expect(identical(server.replay?.data, form), isFalse);
  });

  test('a late result cannot overwrite a different login', () async {
    server.duringRefresh = () async {
      await storage.write(AppConstants.keyAuthToken, 'other-access');
      await storage.write(AppConstants.keyRefreshToken, 'other-refresh');
    };
    await expectLater(dio.get<dynamic>('/a'), throwsA(isA<DioException>()));
    expect(await storage.read(AppConstants.keyAuthToken), 'other-access');
    expect(await storage.read(AppConstants.keyRefreshToken), 'other-refresh');
    expect(expiredCalls, 0);
  });

  test('parallel requests notify expiry only once', () async {
    server.refreshAccepted = false;
    await Future.wait([
      for (final path in ['/a', '/b', '/c'])
        expectLater(dio.get<dynamic>(path), throwsA(isA<DioException>())),
    ]);
    expect(server.refreshCalls, 1);
    expect(expiredCalls, 1);
  });

  test(
    'a wrong password on login does not touch the session or refresh',
    () async {
      await expectLater(
        dio.post<dynamic>(
          '/auth/login',
          data: {'email': 'a@b.c', 'password': 'x'},
        ),
        throwsA(isA<DioException>()),
      );
      expect(server.refreshCalls, 0);
      expect(expiredCalls, 0);
      expect(await storage.read(AppConstants.keyRefreshToken), 'refresh-old');
    },
  );
}
