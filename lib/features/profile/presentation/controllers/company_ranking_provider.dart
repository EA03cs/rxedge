import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../../../core/network/dio_client.dart';
import '../../domain/entities/profile_entities.dart';

/// Builds the "around me" slice of the company leaderboard (previous rep, me,
/// next rep) from the server's leaderboard response. Returns null when the
/// user is not ranked (for example supervisors and admins).
CompanyRankingEntity? buildCompanyRanking(
  Map<String, dynamic> data, {
  required String myUserId,
}) {
  final current = data['currentUser'];
  final myRank = current is Map ? (current['rank'] as num?)?.toInt() ?? 0 : 0;
  if (myRank <= 0) return null;

  final total = (data['totalParticipants'] as num?)?.toInt() ?? 0;
  final list = (data['leaderboard'] as List<dynamic>? ?? const [])
      .whereType<Map<String, dynamic>>()
      .toList();

  RankingEntryEntity toEntry(Map<String, dynamic> m) => RankingEntryEntity(
        rank: (m['rank'] as num?)?.toInt() ?? 0,
        name: m['name']?.toString() ?? '',
        points: ((m['totalChallengeMarks'] ?? m['totalPoints']) as num?)
                ?.toInt() ??
            0,
        isMe: m['id']?.toString() == myUserId,
      );

  final entries = list.map(toEntry).toList();
  final meIndex = entries.indexWhere((e) => e.isMe);
  if (meIndex < 0) {
    // Ranked but outside the returned page: show only the rep's own row.
    final pts = current is Map
        ? ((current['totalChallengeMarks'] ?? current['totalPoints']) as num?)
                ?.toInt() ??
            0
        : 0;
    return CompanyRankingEntity(
      myRank: myRank,
      totalParticipants: total,
      rows: [
        RankingEntryEntity(rank: myRank, name: '', points: pts, isMe: true),
      ],
    );
  }
  final start = meIndex == 0 ? 0 : meIndex - 1;
  final end = (meIndex + 2).clamp(0, entries.length);
  return CompanyRankingEntity(
    myRank: myRank,
    totalParticipants: total,
    rows: entries.sublist(start, end),
  );
}

/// Company ranking, served by `GET /gamification/challenges/leaderboard`
/// (ranked by points among active medical reps).
final companyRankingProvider = FutureProvider.autoDispose
    .family<CompanyRankingEntity?, String>((ref, myUserId) async {
  final dio = ref.watch(dioClientProvider);
  final response = await dio.get<dynamic>(
    ApiEndpoints.leaderboard,
    queryParameters: const {'limit': 500},
  );
  final data = ApiResponseParser.unwrapMap(response.data);
  return buildCompanyRanking(data, myUserId: myUserId);
});
