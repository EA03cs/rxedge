import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rxedge/features/home/data/datasources/home_remote_datasource.dart';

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
      '{"success":true,"data":{"id":"x","tracked":true}}',
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

HomeRemoteDatasourceImpl _datasource(_RecordingAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'))
    ..httpClientAdapter = adapter;
  return HomeRemoteDatasourceImpl(dio: dio);
}

void main() {
  test('recording a lesson open posts once to /learn/lessons/:id/open', () async {
    final adapter = _RecordingAdapter();
    await _datasource(adapter).recordLessonOpen('les_1');

    expect(adapter.requests, hasLength(1));
    final request = adapter.requests.single;
    expect(request.method, 'POST');
    expect(request.uri.toString(), 'https://api.test/api/v1/learn/lessons/les_1/open');
  });

  test('recording a material open posts once to /media/materials/:id/open', () async {
    final adapter = _RecordingAdapter();
    await _datasource(adapter).recordMaterialOpen('mat_1');

    expect(adapter.requests, hasLength(1));
    final request = adapter.requests.single;
    expect(request.method, 'POST');
    expect(
      request.uri.toString(),
      'https://api.test/api/v1/media/materials/mat_1/open',
    );
  });

  test('an empty id is not sent at all', () async {
    final adapter = _RecordingAdapter();
    await _datasource(adapter).recordLessonOpen('  ');
    expect(adapter.requests, isEmpty);
  });

  test('a failed record never throws into the caller', () async {
    final adapter = _RecordingAdapter(fail: true);
    await expectLater(
      _datasource(adapter).recordLessonOpen('les_1'),
      completes,
    );
    expect(adapter.requests, hasLength(1));
  });
}
