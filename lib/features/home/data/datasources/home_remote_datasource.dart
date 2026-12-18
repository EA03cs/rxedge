import 'package:dio/dio.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../../../core/services/logger_service.dart';
import '../models/home_dashboard_dto.dart';

/// Remote Datasource Contract for Home Dashboard
abstract class HomeRemoteDatasource {
  Future<HomeDashboardDto> getHomeDashboard();

  /// `POST /learn/lessons/:id/open` — moves Continue Learning to this lesson.
  Future<void> recordLessonOpen(String lessonId);

  /// `POST /media/materials/:id/open` — moves Continue Learning to this file.
  Future<void> recordMaterialOpen(String materialId);
}

/// Real REST implementation querying `GET /dashboard/home`
/// and optionally `GET /learn/progress` for accurate lesson module ratios.
class HomeRemoteDatasourceImpl implements HomeRemoteDatasource {
  final Dio _dio;

  HomeRemoteDatasourceImpl({required Dio dio}) : _dio = dio;

  @override
  Future<HomeDashboardDto> getHomeDashboard() async {
    final response = await _dio.get<dynamic>(ApiEndpoints.homeDashboard);
    final payload = Map<String, dynamic>.from(
      ApiResponseParser.unwrapMap(response.data),
    );

    if (payload['continueLearningLesson'] != null &&
        payload['lessonProgress'] == null) {
      try {
        final progressResp = await _dio.get<dynamic>(ApiEndpoints.learnProgress);
        final progressMap = ApiResponseParser.unwrapMap(progressResp.data);
        if (progressMap.isNotEmpty) {
          payload['lessonProgress'] = progressMap;
        }
      } catch (_) {
        // Non-fatal: dashboard continues cleanly with default ratio.
      }
    }

    return HomeDashboardDto.fromJson(payload);
  }

  @override
  Future<void> recordLessonOpen(String lessonId) => _postOpen(
        ApiEndpoints.lessonOpen(lessonId),
        'lesson',
        lessonId,
      );

  @override
  Future<void> recordMaterialOpen(String materialId) => _postOpen(
        ApiEndpoints.materialOpen(materialId),
        'material',
        materialId,
      );

  /// Fire-safe: an unrecorded open only costs one Home card, so a failure is
  /// logged and swallowed instead of blocking the screen the rep asked for.
  Future<void> _postOpen(String path, String kind, String id) async {
    if (id.trim().isEmpty) return;
    try {
      await _dio.post<dynamic>(path);
    } catch (e) {
      AppLogger.w('Could not record $kind open ($id): $e');
    }
  }
}
