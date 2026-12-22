import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rxedge/core/network/dio_client.dart';
import 'package:rxedge/features/home/data/datasources/learning_sync.dart';
import 'package:rxedge/features/home/domain/entities/learning_location.dart';

class _RecordingAdapter implements HttpClientAdapter {
  _RecordingAdapter({this.fail = false});

  final bool fail;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (fail) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
        error: 'offline',
      );
    }
    return ResponseBody.fromString(
      '{"success":true,"data":{"location":{"kind":"product","id":"p","section":2,"openedAt":100}}}',
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

SyncLearning _client(_RecordingAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'))
    ..httpClientAdapter = adapter;
  final container = ProviderContainer(
    overrides: [dioClientProvider.overrideWithValue(dio)],
  );
  addTearDown(container.dispose);
  return container.read(syncLearningProvider);
}

void main() {
  const event = (
    location: (kind: 'product', id: 'p', section: 2),
    openedAt: 100,
  );
  test('sync sends the activity and parses the server result', () async {
    final adapter = _RecordingAdapter();
    expect(await _client(adapter)('alice', event), event);
    final request = adapter.requests.single;
    expect(request.method, 'POST');
    expect(request.uri.path, '/api/v1/dashboard/learning-location');
    expect(request.data, {
      'accountId': 'alice',
      'location': learningEventJson(event),
    });
  });

  test('reading from another device does not post cached activity', () async {
    final adapter = _RecordingAdapter();
    expect(await _client(adapter)('alice', null), event);
    expect(adapter.requests.single.data, {'accountId': 'alice'});
  });

  test('network failures reach the retry handler', () async {
    await expectLater(
      _client(_RecordingAdapter(fail: true))('alice', event),
      throwsA(isA<DioException>()),
    );
  });
}
