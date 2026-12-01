import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:rxedge/core/utils/result.dart';
import 'package:rxedge/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:rxedge/features/profile/domain/entities/profile_entities.dart';
import 'package:rxedge/features/profile/domain/repositories/profile_repository.dart';
import 'package:rxedge/features/profile/presentation/controllers/company_ranking_provider.dart';
import 'package:rxedge/features/profile/presentation/screens/profile_screen.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/render_harness.dart';

class _Repo extends Mock implements ProfileRepository {}

void main() {
  testWidgets('profile renders at 390', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await loadRenderFonts();
    final repo = _Repo();
    when(() => repo.getProfile()).thenAnswer(
      (_) async => Result.success(
        UserProfileEntity(
          id: 'u1',
          displayName: 'Ahmed Mansour',
          email: 'a@b.c',
          employeeId: 'MR-1',
          territory: 'Cairo',
          role: 'Medical Representative',
          points: 120,
          badges: [
            BadgeEntity(
              id: 'b',
              name: 'B',
              description: '',
              earnedAt: DateTime(2026, 1, 1),
            ),
          ],
        ),
      ),
    );
    final app = renderApp(
      Builder(
        builder: (c) => MediaQuery(
          data: MediaQuery.of(c).copyWith(padding: const EdgeInsets.only(top: 44)),
          child: const ProfileScreen(),
        ),
      ),
      overrides: [
        profileRepositoryProvider.overrideWithValue(repo),
        companyRankingProvider.overrideWith(
          (ref, id) async => buildCompanyRanking({
            'totalParticipants': 30,
            'currentUser': {'rank': 8, 'totalChallengeMarks': 120},
            'leaderboard': [
              {'rank': 7, 'id': 'x', 'name': 'Mona S.', 'totalChallengeMarks': 140},
              {'rank': 8, 'id': 'u1', 'name': 'Ahmed Mansour', 'totalChallengeMarks': 120},
              {'rank': 9, 'id': 'y', 'name': 'Karim A.', 'totalChallengeMarks': 110},
            ],
          }, myUserId: id),
        ),
      ],
    );
    await renderAt(tester, app, name: 'profile', width: 390);
  });


  testWidgets('profile dark renders at 390', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await loadRenderFonts();
    final repo = _Repo();
    when(() => repo.getProfile()).thenAnswer(
      (_) async => Result.success(
        UserProfileEntity(
          id: 'u1',
          displayName: 'Ahmed Mansour',
          email: 'a@b.c',
          employeeId: 'MR-1',
          territory: 'Cairo',
          role: 'Medical Representative',
          points: 120,
          badges: [
            BadgeEntity(
              id: 'b',
              name: 'B',
              description: '',
              earnedAt: DateTime(2026, 1, 1),
            ),
          ],
        ),
      ),
    );
    final app = renderApp(
      Builder(
        builder: (c) => MediaQuery(
          data: MediaQuery.of(c).copyWith(padding: const EdgeInsets.only(top: 44)),
          child: const ProfileScreen(),
        ),
      ),
      dark: true,
      overrides: [
        profileRepositoryProvider.overrideWithValue(repo),
        companyRankingProvider.overrideWith(
          (ref, id) async => buildCompanyRanking({
            'totalParticipants': 30,
            'currentUser': {'rank': 8, 'totalChallengeMarks': 120},
            'leaderboard': [
              {'rank': 7, 'id': 'x', 'name': 'Mona S.', 'totalChallengeMarks': 140},
              {'rank': 8, 'id': 'u1', 'name': 'Ahmed Mansour', 'totalChallengeMarks': 120},
              {'rank': 9, 'id': 'y', 'name': 'Karim A.', 'totalChallengeMarks': 110},
            ],
          }, myUserId: id),
        ),
      ],
    );
    await renderAt(tester, app, name: 'profile_dark', width: 390);
  });

  test('buildCompanyRanking picks neighbours and handles unranked', () {
    final lb = [
      for (var i = 1; i <= 5; i++)
        {'rank': i, 'id': 'u$i', 'name': 'Rep $i', 'totalChallengeMarks': 100 - i},
    ];
    final r = buildCompanyRanking({
      'totalParticipants': 5,
      'currentUser': {'rank': 1},
      'leaderboard': lb,
    }, myUserId: 'u1')!;
    expect(r.rows.map((e) => e.rank), [1, 2]);
    final m = buildCompanyRanking({
      'totalParticipants': 5,
      'currentUser': {'rank': 3},
      'leaderboard': lb,
    }, myUserId: 'u3')!;
    expect(m.rows.map((e) => e.rank), [2, 3, 4]);
    expect(m.rows[1].isMe, isTrue);
    expect(
      buildCompanyRanking({'currentUser': {'rank': 0}, 'leaderboard': lb}, myUserId: 'u3'),
      isNull,
    );
  });
}
