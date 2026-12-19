import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/home_repository_impl.dart';

/// Records that the rep actually opened a lesson or a material, wherever they
/// opened it from.
///
/// Home's Continue Learning card shows the last item the rep touched, so every
/// entry point has to report the open — not only the card itself, or the card
/// never moves when the rep comes in from the library, the lesson player or
/// search.
///
/// Best effort by design: the repository swallows failures and navigation never
/// waits for the call.
void trackLessonOpened(WidgetRef ref, String? lessonId) {
  final id = lessonId?.trim() ?? '';
  if (id.isEmpty) return;
  unawaited(ref.read(homeRepositoryProvider).recordLessonOpen(id));
}

void trackMaterialOpened(WidgetRef ref, String? materialId) {
  final id = materialId?.trim() ?? '';
  if (id.isEmpty) return;
  unawaited(ref.read(homeRepositoryProvider).recordMaterialOpen(id));
}
