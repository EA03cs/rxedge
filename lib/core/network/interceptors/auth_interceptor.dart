import 'package:dio/dio.dart';
import '../../config/app_constants.dart';
import '../../storage/secure_storage_service.dart';
import '../../utils/uuid_v4.dart';
import '../api_endpoints.dart';
import '../api_response.dart';

/// Attaches Bearer access token to authenticated requests and handles
/// transparent single-flight refresh token rotation on HTTP 401 responses.
class AuthInterceptor extends QueuedInterceptor {
  final SecureStorageService _storageService;
  final String? refreshBaseUrl;
  final void Function()? onSessionExpired;
  final Dio? _overrideRefreshDio;
  final void Function(String)? onTokenRefreshed;
  final String? Function()? currentAccount;
  String? _previousAuthorization;
  String? _rotatedAccess;

  AuthInterceptor(
    this._storageService, {
    this.refreshBaseUrl,
    this.onSessionExpired,
    this.onTokenRefreshed,
    this.currentAccount,
    Dio? refreshDio,
  }) : _overrideRefreshDio = refreshDio;

  bool _isAuthPublicEndpoint(String path) {
    return path.endsWith(ApiEndpoints.login) ||
        path.endsWith(ApiEndpoints.refresh) ||
        path.endsWith(ApiEndpoints.forgotPassword);
  }

  bool _shouldAttachAuth(RequestOptions options) {
    if (_isAuthPublicEndpoint(options.uri.path)) return false;

    final effectiveBase = refreshBaseUrl ?? options.baseUrl;
    if (effectiveBase.isEmpty) {
      final uri = Uri.tryParse(options.path);
      return uri == null || !uri.hasScheme;
    }

    final api = Uri.tryParse(effectiveBase);
    return api != null &&
        api.host.isNotEmpty &&
        options.uri.scheme == api.scheme &&
        options.uri.host == api.host &&
        options.uri.port == api.port;
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (_shouldAttachAuth(options)) {
      String? token;
      try {
        token = await _storageService.read(AppConstants.keyAuthToken);
      } catch (_) {
        token = null;
      }
      final owner = options.headers['X-Sync-Account'];
      if (owner != null &&
          (owner != currentAccount?.call() || token == null || token.isEmpty)) {
        return handler.reject(
          DioException(
            requestOptions: options,
            type: DioExceptionType.cancel,
            message: 'Offline sync account changed',
          ),
        );
      }
      if (token != null && token.isNotEmpty) {
        options.headers[AppConstants.headerAuthorization] =
            '${AppConstants.headerBearerPrefix}$token';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final req = err.requestOptions;
    final sent = req.headers[AppConstants.headerAuthorization]?.toString();
    if (err.response?.statusCode != 401 ||
        !_shouldAttachAuth(req) ||
        sent == null ||
        req.extra['_retriedAfterRefresh'] == true ||
        req.cancelToken?.isCancelled == true) {
      return handler.next(err);
    }

    try {
      final current = await _storageService.read(AppConstants.keyAuthToken);
      if (current == null || current.isEmpty) return handler.next(err);
      var access = current;
      if (sent != '${AppConstants.headerBearerPrefix}$current') {
        // Replay queued requests only across our own rotation, never across logins.
        if (sent != _previousAuthorization || current != _rotatedAccess) {
          return handler.next(err);
        }
      } else {
        final refresh = await _storageService.read(
          AppConstants.keyRefreshToken,
        );
        if (refresh == null || refresh.isEmpty) {
          await _clearSessionAndNotify();
          return handler.next(err);
        }
        try {
          final next = await _performRefresh(
            refreshToken: refresh,
            previousAccess: current,
            baseUrl: refreshBaseUrl ?? req.baseUrl,
            acceptLanguage: req.headers[AppConstants.headerAcceptLanguage]
                ?.toString(),
          );
          if (next == null) return handler.next(err);
          _previousAuthorization = sent;
          _rotatedAccess = access = next;
          onTokenRefreshed?.call(next);
        } on DioException catch (failure) {
          final status = failure.response?.statusCode;
          if ((status == 401 || status == 403) &&
              await _sameSession(current, refresh)) {
            await _clearSessionAndNotify();
          }
          // A timeout, server failure or rate limit leaves the session intact.
          return handler.next(failure.copyWith(requestOptions: req));
        }
      }

      // Replay errors belong to the original operation, not to refresh.
      final response = await _retryWithToken(req, access);
      return handler.resolve(response);
    } on DioException catch (failure) {
      return handler.next(failure);
    } catch (failure) {
      return handler.next(DioException(requestOptions: req, error: failure));
    }
  }

  Future<bool> _sameSession(String access, String refresh) async =>
      await _storageService.read(AppConstants.keyAuthToken) == access &&
      await _storageService.read(AppConstants.keyRefreshToken) == refresh;

  Future<String?> _performRefresh({
    required String refreshToken,
    required String previousAccess,
    required String baseUrl,
    String? acceptLanguage,
  }) async {
    final client =
        _overrideRefreshDio ??
        Dio(
          BaseOptions(
            baseUrl: baseUrl,
            connectTimeout: AppConstants.connectTimeout,
            receiveTimeout: AppConstants.receiveTimeout,
            headers: {
              AppConstants.headerContentType:
                  AppConstants.headerContentTypeJson,
              AppConstants.headerAccept: AppConstants.headerContentTypeJson,
              AppConstants.headerAcceptLanguage: ?acceptLanguage,
            },
          ),
        );

    // Persist before sending. If the response is lost, the next attempt
    // (even after a restart) can recover this same rotation.
    var requestId = await _storageService.read(
      AppConstants.keyRefreshRequestId,
    );
    if (requestId == null || requestId.isEmpty) {
      requestId = UuidV4.generate();
      await _storageService.write(AppConstants.keyRefreshRequestId, requestId);
    }
    final response = await client.post<dynamic>(
      ApiEndpoints.refresh,
      data: <String, dynamic>{
        'refreshToken': refreshToken,
        'requestId': requestId,
      },
    );

    final data = ApiResponseParser.unwrapMap(response.data);
    final newAccess = data['accessToken'];
    final newRefresh = data['refreshToken'];
    if (newAccess is! String ||
        newAccess.isEmpty ||
        newRefresh is! String ||
        newRefresh.isEmpty) {
      throw const FormatException('Incomplete session response');
    }
    if (!await _sameSession(previousAccess, refreshToken)) return null;
    // Save the replacement first so a later access-token write failure is recoverable.
    await _storageService.write(AppConstants.keyRefreshToken, newRefresh);
    await _storageService.write(AppConstants.keyAuthToken, newAccess);
    await _storageService.delete(AppConstants.keyRefreshRequestId);
    return newAccess;
  }

  Future<Response<dynamic>> _retryWithToken(
    RequestOptions failedRequest,
    String accessToken,
  ) async {
    final client =
        _overrideRefreshDio ??
        Dio(
          BaseOptions(
            baseUrl: failedRequest.baseUrl,
            connectTimeout: failedRequest.connectTimeout,
            receiveTimeout: failedRequest.receiveTimeout,
          ),
        );

    final headers = Map<String, dynamic>.from(failedRequest.headers);
    headers[AppConstants.headerAuthorization] =
        '${AppConstants.headerBearerPrefix}$accessToken';

    final extra = Map<String, dynamic>.from(failedRequest.extra);
    extra['_retriedAfterRefresh'] = true;

    dynamic body = failedRequest.data;
    if (body is FormData) body = body.clone();
    if (failedRequest.uri.path.endsWith(ApiEndpoints.logout)) {
      body = {
        'refreshToken': await _storageService.read(
          AppConstants.keyRefreshToken,
        ),
      };
    }
    return client.fetch<dynamic>(
      failedRequest.copyWith(headers: headers, extra: extra, data: body),
    );
  }

  Future<void> _clearSessionAndNotify() async {
    _previousAuthorization = null;
    _rotatedAccess = null;
    await _storageService.delete(AppConstants.keyAuthToken);
    await _storageService.delete(AppConstants.keyRefreshToken);
    await _storageService.delete(AppConstants.keyRefreshRequestId);
    onSessionExpired?.call();
  }
}
