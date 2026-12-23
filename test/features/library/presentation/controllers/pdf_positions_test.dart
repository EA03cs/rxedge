import 'dart:async';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:rxedge/core/storage/storage_initializer.dart';
import 'package:rxedge/features/library/presentation/controllers/pdf_positions.dart';

void main() {
  const file = (kind: 'material', id: 'x');
  const study = (kind: 'study', id: 'x');
  test(
    'offline positions survive restart separately per account and file',
    () async {
      final directory = await Directory.systemTemp.createTemp('pdf_resume_');
      Hive.init(directory.path);
      addTearDown(() async {
        await Hive.close();
        await directory.delete(recursive: true);
      });
      final box = await Hive.openBox<String>(
        StorageInitializer.preferencesBoxName,
      );
      final alice = PdfPositions(
        'alice',
        (_, _, _) async => throw const SocketException('offline'),
      );
      alice.change(file, 15);
      alice.change(study, 8);
      expect(await alice.restore(file), 15);
      await alice.flush();
      alice.dispose();
      await box.close();
      await Hive.openBox<String>(StorageInitializer.preferencesBoxName);
      final bob = PdfPositions('bob', (_, _, _) async => null);
      expect(await bob.restore(file), 1);
      bob.dispose();
      final sent = <PdfDocumentKey, int>{};
      final online = PdfPositions('alice', (owner, key, pending) async {
        expect(owner, 'alice');
        if (pending != null) sent[key] = pending.page;
        return pending;
      });
      addTearDown(online.dispose);
      await online.flush();
      expect(sent, {file: 15, study: 8});
      sent.clear();
      await online.flush();
      expect(sent, isEmpty);
      expect(await online.restore(file), 15);
    },
  );

  test(
    'a late reply cannot overwrite page changes including moving backwards',
    () async {
      final first = Completer<PdfPosition?>();
      final saves = <int>[];
      final positions = PdfPositions('alice', (_, _, pending) async {
        if (pending == null) return first.future;
        saves.add(pending.page);
        return pending;
      });
      addTearDown(positions.dispose);
      final reading = positions.restore(file);
      positions.change(file, 12);
      positions.change(file, 4);
      first.complete((page: 8, changedAt: 10));
      expect(await reading, 4);
      await positions.flush();
      expect(saves, [4]);
    },
  );

  test(
    'a fresh device reads the server position without writing page one',
    () async {
      final positions = PdfPositions('alice', (_, _, pending) async {
        expect(pending, isNull);
        return (page: 15, changedAt: 123);
      });
      addTearDown(positions.dispose);
      expect(await positions.restore(file), 15);
      await positions.flush();
    },
  );

  test('signed-out viewers do not transmit activity', () async {
    final positions = PdfPositions(
      null,
      (_, _, _) async => fail('unexpected request'),
    );
    addTearDown(positions.dispose);
    positions.change(file, 7);
    expect(await positions.restore(file), 1);
  });
}
