import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/logger_service.dart';
import '../../../core/storage/storage_initializer.dart';
import '../../auth/presentation/controllers/auth_controller.dart';
import '../data/datasources/learning_sync.dart';
import '../domain/entities/learning_location.dart';

export '../domain/entities/learning_location.dart';

final learningLocationProvider =
    StateNotifierProvider<LearningTracker, LearningLocation?>((ref) {
      return LearningTracker(
        ref.watch(activeAccountIdProvider),
        ref.watch(syncLearningProvider),
      );
    });

/// Keep one pending open per account. A newer open supersedes any older
/// offline activity. Only an acknowledged request clears the pending flag.
class LearningTracker extends StateNotifier<LearningLocation?> {
  final String? accountId;
  final SyncLearning _sync;
  LearningEvent? _pending;
  int _generation = 0;
  int _lastTime = 0;
  Timer? _timer;

  String get _key => 'learning.$accountId';

  LearningTracker(this.accountId, this._sync) : super(null) {
    if (accountId == null) return;
    final raw = StorageInitializer.readPreference(_key);
    if (raw == null) return;
    try {
      final data = jsonDecode(raw);
      if (data == null) return;
      if (data case [final String kind, final String id, final int section]) {
        // Legacy local entries have no reliable timestamp. Never upload them.
        state = (kind: kind, id: id, section: section);
        return;
      }
      final event = parseLearningEvent(data);
      state = event.location;
      if (data['pending'] == true) _pending = event;
    } on FormatException {
      // Restore from the server on the next sync.
    }
  }

  void _save(LearningEvent? event) {
    final data = event == null
        ? null
        : {...learningEventJson(event), 'pending': _pending != null};
    unawaited(
      StorageInitializer.writePreference(_key, jsonEncode(data)).catchError((
        Object error,
      ) {
        AppLogger.w('Could not save learning location', error: error);
      }),
    );
  }

  void open(LearningLocation location) {
    if (accountId == null || location.id.trim().isEmpty) return;
    _generation++;
    final now = DateTime.now().millisecondsSinceEpoch;
    _lastTime = now > _lastTime ? now : _lastTime + 1;
    _pending = (location: location, openedAt: _lastTime);
    state = location;
    _save(_pending);
    // Coalesce section changes during fast scrolling.
    _timer?.cancel();
    if (location.kind == 'product') {
      _timer = Timer(const Duration(milliseconds: 300), sync);
    } else {
      unawaited(sync());
    }
  }

  Future<void> sync() async {
    final id = accountId;
    if (id == null) return;
    _timer?.cancel();
    final generation = ++_generation;
    try {
      final event = await _sync(id, _pending);
      if (!mounted || generation != _generation) return;
      _pending = null;
      state = event?.location;
      _save(event);
    } catch (error) {
      AppLogger.w('Learning sync deferred', error: error);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

void rememberLearning(
  WidgetRef ref,
  String kind,
  String id, {
  int section = 0,
}) {
  ref.read(learningLocationProvider.notifier).open((
    kind: kind,
    id: id.trim(),
    section: section,
  ));
}

void trackLessonOpened(WidgetRef ref, String? lessonId) =>
    rememberLearning(ref, 'lesson', lessonId ?? '');

void trackMaterialOpened(WidgetRef ref, String? materialId) =>
    rememberLearning(ref, 'material', materialId ?? '');
