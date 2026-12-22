import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rxedge/core/services/connectivity_service.dart';
import 'package:rxedge/core/services/sync_service.dart';
import 'package:rxedge/core/storage/local_cache_service.dart';
import 'package:rxedge/core/storage/offline_queue_service.dart';
import 'package:rxedge/features/auth/presentation/controllers/auth_controller.dart';

class _Connectivity extends Mock implements ConnectivityService {}

OfflineQueueItem item(String name) => OfflineQueueItem(
  id: 'shared-id',
  endpoint: '/feedback',
  httpMethod: 'POST',
  payload: {'clientSubmissionId': 'common', 'name': name},
  createdAt: DateTime.now(),
);

void main() {
  test(
    'identical offline IDs, retries, drafts, and clearing are isolated across restarts',
    () async {
      final directory = await Directory.systemTemp.createTemp('rxedge_queues_');
      Hive.init(directory.path);
      addTearDown(() async {
        await Hive.close();
        await directory.delete(recursive: true);
      });
      final box = await Hive.openBox<String>(OfflineQueueService.queueBoxName);
      await Hive.openBox<String>(LocalCacheService.cacheBoxName);
      await box.put('legacy', jsonEncode(item('unknown').toJson()));

      final owner = StateProvider<String?>((_) => 'alice');
      final container = ProviderContainer(
        overrides: [
          activeAccountIdProvider.overrideWith((ref) => ref.watch(owner)),
        ],
      );
      addTearDown(container.dispose);
      OfflineQueueService queue() =>
          container.read(offlineQueueServiceProvider);
      LocalCacheService cache() => container.read(localCacheServiceProvider);
      void switchTo(String? id) => container.read(owner.notifier).state = id;
      expect(queue().pendingItems, isEmpty);
      queue().enqueue(item('alice'));
      queue().markFailed('shared-id', statusCode: 400);
      cache().put('draft', 'alice');
      switchTo(null);
      expect(queue().pendingItems, isEmpty);
      switchTo('bob');
      expect(queue().pendingItems, isEmpty);
      expect(cache().get<String>('draft'), isNull);
      queue().enqueue(item('bob'));
      cache().put('draft', 'bob');
      expect(queue().failedCount, 0);
      await Hive.close();
      final reopened = await Hive.openBox<String>(
        OfflineQueueService.queueBoxName,
      );
      await Hive.openBox<String>(LocalCacheService.cacheBoxName);
      switchTo('alice');
      expect(queue().failedItems.single.payload['name'], 'alice');
      expect(cache().get<String>('draft'), 'alice');
      cache().clear();
      queue().clear();
      switchTo('bob');
      expect(queue().pendingItems.single.payload['name'], 'bob');
      expect(cache().get<String>('draft'), 'bob');
      expect(reopened.containsKey('legacy'), isTrue);
    },
  );

  test(
    'a missing offline attachment never sends an incomplete report',
    () async {
      final queue = OfflineQueueService(accountId: 'alice')
        ..enqueue(
          item('alice').copyWith(
            payload: {'localAttachmentPath': 'missing-attachment.jpg'},
          ),
        );
      final connectivity = _Connectivity();
      when(connectivity.checkIsOnline).thenAnswer((_) async => true);
      final dio = Dio();
      var attempts = 0;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            attempts++;
            handler.resolve(
              Response<dynamic>(requestOptions: request, statusCode: 200),
            );
          },
        ),
      );
      final sync = SyncService(
        dio: dio,
        queueService: queue,
        cacheService: LocalCacheService(),
        connectivityService: connectivity,
      );
      expect(await sync.flushQueue(), 0);
      expect(attempts, 0);
      expect(queue.pendingCount, 1);
      sync.dispose();
    },
  );

  test(
    'a switch during connectivity check cancels replay and preserves the pending item',
    () async {
      final queue = OfflineQueueService(accountId: 'alice')
        ..enqueue(item('alice'));
      final connectivity = _Connectivity();
      final online = Completer<bool>();
      when(connectivity.checkIsOnline).thenAnswer((_) => online.future);
      final dio = Dio();
      var sent = 0;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (req, handler) {
            sent++;
            expect(req.headers['X-Sync-Account'], 'alice');
            handler.resolve(
              Response<dynamic>(requestOptions: req, statusCode: 200),
            );
          },
        ),
      );
      SyncService service() => SyncService(
        dio: dio,
        queueService: queue,
        cacheService: LocalCacheService(),
        connectivityService: connectivity,
      );
      final old = service();
      final waiting = old.flushQueue();
      old.dispose();
      online.complete(true);
      expect(await waiting, 0);
      expect(sent, 0);
      expect(queue.pendingItems.single.retryCount, 0);
      final active = service();
      expect(await active.flushQueue(), 1);
      expect(sent, 1);
      expect(queue.pendingItems, isEmpty);
    },
  );
}
