import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:rxedge/core/storage/storage_initializer.dart';
import 'package:rxedge/features/home/presentation/open_tracking.dart';

void main() {
  const product = (kind: 'product', id: 'p1', section: 3);
  const file = (kind: 'material', id: 'm1', section: 0);

  test(
    'offline activity survives restart, then the server resolves a conflict',
    () async {
      final directory = await Directory.systemTemp.createTemp('rxedge_sync_');
      Hive.init(directory.path);
      addTearDown(() async {
        await Hive.close();
        await directory.delete(recursive: true);
      });
      final box = await Hive.openBox<String>(
        StorageInitializer.preferencesBoxName,
      );
      LearningEvent? original;
      final offline = LearningTracker('alice', (_, event) async {
        original = event;
        throw const SocketException('offline');
      });
      offline.open(product);
      await offline.sync();
      offline.dispose();
      await box.close();
      await Hive.openBox<String>(StorageInitializer.preferencesBoxName);
      final requests = <LearningEvent?>[];
      final online = LearningTracker('alice', (_, event) async {
        requests.add(event);
        return (location: file, openedAt: original!.openedAt + 100);
      });
      addTearDown(online.dispose);
      expect(online.state, product);
      await online.sync();
      expect(online.state, file);
      await online.sync();
      expect(requests, [original, null]);
      final other = LearningTracker('bob', (_, event) async => event);
      addTearDown(other.dispose);
      expect(other.state, isNull);
    },
  );

  test('a late read cannot erase a newer open', () async {
    final read = Completer<LearningEvent?>();
    final tracker = LearningTracker(
      'alice',
      (_, event) async => event ?? await read.future,
    );
    addTearDown(tracker.dispose);
    final pending = tracker.sync();
    tracker.open(file);
    read.complete(null);
    await pending;
    expect(tracker.state, file);
  });

  test('signed out users and blank IDs never send activity', () async {
    var calls = 0;
    for (final user in [null, 'alice']) {
      final tracker = LearningTracker(user, (_, event) async {
        calls++;
        return event;
      });
      tracker.open(user == null ? file : (kind: 'lesson', id: ' ', section: 0));
      tracker.dispose();
    }
    expect(calls, 0);
  });
}
