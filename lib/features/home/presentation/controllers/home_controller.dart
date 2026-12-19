import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/home_repository_impl.dart';
import '../../domain/entities/home_dashboard_entity.dart';

/// Home Controller managing Home Dashboard state
///
/// Follows Architecture Contracts:
/// 1. "AsyncNotifier per screen or flow."
/// 2. "Every async state is exposed as AsyncValue and rendered with shared widgets."
/// 3. "Widgets are dumb: no business logic, no API calls inside widgets."
class HomeController extends AutoDisposeAsyncNotifier<HomeDashboardEntity> {
  bool _disposed = false;

  @override
  Future<HomeDashboardEntity> build() async {
    ref.onDispose(() => _disposed = true);
    final repository = ref.watch(homeRepositoryProvider);
    // Always ask the server: a cached dashboard may describe a lesson or a
    // material the rep has since left behind, and Home must not present that
    // as current. The repository still falls back to the cached copy when the
    // request fails, so offline keeps working.
    final result = await repository.getHomeDashboard(forceRefresh: true);

    return result.when(
      success: (data) => data,
      failure: (failure) => throw failure,
    );
  }

  /// Re-reads the dashboard from the server without blanking the screen.
  ///
  /// Used when Home comes back into view after the rep opened something: the
  /// Continue Learning card has to show the server's current answer, not the
  /// value the screen was built with. A failure leaves the current data in
  /// place instead of throwing the screen away.
  Future<void> refreshQuietly() async {
    final repository = ref.read(homeRepositoryProvider);
    final result = await repository.getHomeDashboard(forceRefresh: true);
    if (_disposed) return;
    result.when(
      success: (data) => state = AsyncValue.data(data),
      failure: (_) {
        // Keep what is on screen; pull-to-refresh and the next visit retry.
      },
    );
  }

  /// Forces remote refresh (e.g. from pull-to-refresh)
  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(homeRepositoryProvider);
      final result = await repository.getHomeDashboard(forceRefresh: true);

      return result.when(
        success: (data) => data,
        failure: (failure) => throw failure,
      );
    });
  }
}

/// Riverpod Provider for HomeController
final homeControllerProvider =
    AutoDisposeAsyncNotifierProvider<HomeController, HomeDashboardEntity>(
  HomeController.new,
);
