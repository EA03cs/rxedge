import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/services/logger_service.dart';
import '../../../../core/storage/storage_initializer.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';

typedef PdfDocumentKey = ({String kind, String id});
typedef PdfPosition = ({int page, int changedAt});
typedef SyncPdf =
    Future<PdfPosition?> Function(
      String account,
      PdfDocumentKey doc,
      PdfPosition? pending,
    );

PdfPosition _parse(dynamic value) {
  if (value case {'page': final int page, 'changedAt': final int time}) {
    if (page > 0 && page <= 1000000 && time > 0) {
      return (page: page, changedAt: time);
    }
  }
  throw const FormatException('Invalid PDF position');
}

final pdfPositionsProvider = Provider<PdfPositions>((ref) {
  final account = ref.watch(activeAccountIdProvider);
  final positions = PdfPositions(account, (owner, doc, pending) async {
    final response = await ref
        .read(dioClientProvider)
        .post<dynamic>(
          ApiEndpoints.pdfPosition,
          data: {
            'accountId': owner,
            'kind': doc.kind,
            'id': doc.id,
            if (pending != null)
              'position': {
                'page': pending.page,
                'changedAt': pending.changedAt,
              },
          },
        );
    final data = ApiResponseParser.unwrapMap(response.data);
    if (!data.containsKey('position')) {
      throw const FormatException('Missing position');
    }
    return data['position'] == null ? null : _parse(data['position']);
  });
  ref.onDispose(positions.dispose);
  return positions;
});

/// Page numbers are one-based. Later changes win even when reading backwards.
class PdfPositions {
  final String? account;
  final SyncPdf _sync;
  final _positions = <PdfDocumentKey, PdfPosition>{};
  final _pending = <PdfDocumentKey>{};
  final _timers = <PdfDocumentKey, Timer>{};
  bool _disposed = false;
  String get _key => 'pdf.positions.$account';

  PdfPositions(this.account, this._sync) {
    if (account == null) return;
    final raw = StorageInitializer.readPreference(_key);
    if (raw == null) return;
    try {
      final rows = jsonDecode(raw);
      if (rows is! List) return;
      for (final row in rows) {
        if (row case {'kind': final String kind, 'id': final String id}) {
          final doc = (kind: kind, id: id);
          _positions[doc] = _parse(row);
          if (row['pending'] == true) _pending.add(doc);
        }
      }
    } on FormatException {
      AppLogger.w('Invalid cached PDF position');
    }
  }

  void _save() {
    final rows = [
      for (final entry in _positions.entries)
        {
          'kind': entry.key.kind,
          'id': entry.key.id,
          'page': entry.value.page,
          'changedAt': entry.value.changedAt,
          'pending': _pending.contains(entry.key),
        },
    ];
    unawaited(
      StorageInitializer.writePreference(_key, jsonEncode(rows)).catchError(
        (Object e) => AppLogger.w('PDF cache write failed', error: e),
      ),
    );
  }

  void change(PdfDocumentKey doc, int page) {
    if (_disposed ||
        account == null ||
        doc.id.isEmpty ||
        page < 1 ||
        page > 1000000) {
      return;
    }
    final previous = _positions[doc];
    if (previous?.page == page) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    final last = previous?.changedAt ?? 0;
    _positions[doc] = (page: page, changedAt: now > last ? now : last + 1);
    _pending.add(doc);
    _save();
    _timers.remove(doc)?.cancel();
    _timers[doc] = Timer(const Duration(milliseconds: 550), () => send(doc));
  }

  Future<int> restore(PdfDocumentKey doc) async {
    final owner = account;
    if (_disposed || owner == null || doc.id.isEmpty) return 1;
    final before = _positions[doc];
    final pending = _pending.contains(doc) ? before : null;
    try {
      final remote = await _sync(
        owner,
        doc,
        pending,
      ).timeout(const Duration(seconds: 3));
      if (_disposed) return 1;
      if (before == _positions[doc] && remote != null) {
        _positions[doc] = remote;
        _pending.remove(doc);
        _save();
      }
    } catch (e) {
      AppLogger.w('PDF sync deferred', error: e);
    }
    return _positions[doc]?.page ?? 1;
  }

  Future<void> send(PdfDocumentKey doc) async {
    _timers.remove(doc)?.cancel();
    if (_pending.contains(doc)) await restore(doc);
  }

  Future<void> flush() async {
    for (final doc in _pending.toList()) {
      if (_disposed) return;
      await send(doc);
    }
  }

  void dispose() {
    _disposed = true;
    for (final timer in _timers.values) {
      timer.cancel();
    }
  }
}
