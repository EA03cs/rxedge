import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../../../core/network/dio_client.dart';

/// Server-driven stats for the Eye-Know hero card: credits earned (sum of
/// the user's quiz attempts), achievements (badges awarded to the user) and
/// the quarterly badge for the current quarter (if the dashboard defined one).
class EyeKnowStats {
  final int creditsEarned;
  final int achievements;
  final QuarterlyBadgeInfo? quarterlyBadge;
  final List<QuizSubmission> submissions;

  const EyeKnowStats({
    required this.creditsEarned,
    required this.achievements,
    this.quarterlyBadge,
    this.submissions = const [],
  });
}

/// One of the user's real quiz attempts (monthly submissions list).
class QuizSubmission {
  final String title;
  final int percentage;
  final bool passed;
  final DateTime? completedAt;

  const QuizSubmission({
    required this.title,
    required this.percentage,
    required this.passed,
    this.completedAt,
  });
}

class QuarterlyBadgeInfo {
  final String id;
  final String title;
  final String criteria;
  final String? iconUrl;
  final bool earned;

  const QuarterlyBadgeInfo({
    required this.id,
    required this.title,
    required this.criteria,
    this.iconUrl,
    required this.earned,
  });
}

int currentQuarter(DateTime now) => ((now.month - 1) ~/ 3) + 1;

final eyeKnowStatsProvider = FutureProvider.autoDispose<EyeKnowStats>((
  ref,
) async {
  final dio = ref.watch(dioClientProvider);
  final now = DateTime.now();

  Future<List<Map<String, dynamic>>> list(
    String path, {
    Map<String, dynamic>? query,
    List<String> keys = const ['items', 'results'],
  }) async {
    try {
      final r = await dio.get<dynamic>(path, queryParameters: query);
      return ApiResponseParser.unwrapList(r.data, nestedKeys: keys);
    } catch (_) {
      return const [];
    }
  }

  final results = await Future.wait([
    list(
      ApiEndpoints.myQuizAttempts,
      keys: const ['items', 'attempts', 'results'],
    ),
    list(ApiEndpoints.myBadges, keys: const ['items', 'badges']),
    list(
      ApiEndpoints.badges,
      query: {'quarter': currentQuarter(now), 'year': now.year},
      keys: const ['items', 'badges'],
    ),
  ]);

  var credits = 0;
  for (final a in results[0]) {
    credits +=
        (a['challengeMarksAwarded'] as num?)?.toInt() ??
        (a['pointsEarned'] as num?)?.toInt() ??
        (a['pointsAwarded'] as num?)?.toInt() ??
        0;
  }
  final myBadgeIds = results[1].map((b) => b['badgeId']?.toString()).toSet();

  QuarterlyBadgeInfo? badge;
  for (final b in results[2]) {
    final q = (b['quarter'] as num?)?.toInt();
    final y = (b['year'] as num?)?.toInt();
    if (q == currentQuarter(now) && y == now.year) {
      final id = b['id']?.toString() ?? '';
      badge = QuarterlyBadgeInfo(
        id: id,
        title: b['title']?.toString() ?? '',
        criteria: b['achievementCriteria']?.toString() ?? '',
        iconUrl: b['iconUrl']?.toString(),
        earned: myBadgeIds.contains(id),
      );
      break;
    }
  }

  final submissions = results[0]
      .map((a) => QuizSubmission(
            title: a['quizTitle']?.toString() ?? a['title']?.toString() ?? '',
            percentage: (a['percentageScore'] as num?)?.toInt() ??
                (a['score'] as num?)?.toInt() ??
                0,
            passed: a['isPassed'] == true,
            completedAt: DateTime.tryParse(
                a['completedAt']?.toString() ?? a['createdAt']?.toString() ?? ''),
          ))
      .toList()
    ..sort((a, b) => (b.completedAt ?? DateTime(0)).compareTo(a.completedAt ?? DateTime(0)));

  return EyeKnowStats(
    submissions: submissions,
    creditsEarned: credits,
    achievements: results[1].length,
    quarterlyBadge: badge,
  );
});
