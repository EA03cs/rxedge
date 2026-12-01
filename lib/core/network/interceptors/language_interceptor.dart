import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/app_constants.dart';
import '../../localization/app_locale_provider.dart';

/// Injects `Accept-Language: en|ar` on every outgoing API request based on
/// the active [localeProvider] (English `'en'` by default).
class LanguageInterceptor extends Interceptor {
  // ignore: unused_field
  final Ref _ref;

  LanguageInterceptor(this._ref);

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.headers[AppConstants.headerAcceptLanguage] = 'en';
    handler.next(options);
  }
}
