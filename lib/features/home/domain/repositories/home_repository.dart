import '../../../../core/utils/result.dart';
import '../entities/home_dashboard_entity.dart';

/// Abstract Home Repository Contract
///
/// Follows Clean Architecture Dependency Rule:
/// "presentation -> domain <- data. Domain has zero Flutter/Dio/Hive imports."
abstract class HomeRepository {
  Future<Result<HomeDashboardEntity>> getHomeDashboard({bool forceRefresh = false});

  /// Records that the rep opened a lesson, so Home can resume it next time.
  ///
  /// The backend also records an open when the lesson detail endpoint is read.
  /// The app renders lessons from the already-fetched list and never calls
  /// that endpoint, so this is the only event for a Home-initiated open.
  /// Never throws: tracking must not break navigation.
  Future<void> recordLessonOpen(String lessonId);

  /// Records that the rep opened a material (same rules as lessons).
  Future<void> recordMaterialOpen(String materialId);
}
