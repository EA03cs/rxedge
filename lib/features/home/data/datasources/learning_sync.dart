import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../../../core/network/dio_client.dart';
import '../../domain/entities/learning_location.dart';

typedef SyncLearning =
    Future<LearningEvent?> Function(String accountId, LearningEvent? pending);

final syncLearningProvider = Provider<SyncLearning>((ref) {
  final dio = ref.watch(dioClientProvider);
  return (accountId, pending) async {
    final response = await dio.post<dynamic>(
      ApiEndpoints.learningLocation,
      data: {
        'accountId': accountId,
        if (pending != null) 'location': learningEventJson(pending),
      },
    );
    final data = ApiResponseParser.unwrapMap(response.data);
    if (!data.containsKey('location')) {
      throw const FormatException('Missing learning location');
    }
    return data['location'] == null
        ? null
        : parseLearningEvent(data['location']);
  };
});
