import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../app/l10n/l10n.dart';
import '../../../../app/theme/theme.dart';
import '../../../../core/components/status_badge.dart';
import '../../../../core/utils/formatters.dart';
import '../../../challenges/presentation/screens/challenges_screen.dart';
import '../../domain/entities/home_dashboard_entity.dart';
import 'home_latest_updates.dart';

/// Home "Latest challenges": the next challenge (when one is scheduled) plus
/// the quizzes the rep can still take. Nothing renders when both are empty.
class HomeChallengesSection extends StatelessWidget {
  final UpcomingChallengeEntity? upcomingChallenge;
  final List<UpcomingQuizEntity> quizzes;

  const HomeChallengesSection({
    super.key,
    this.upcomingChallenge,
    this.quizzes = const [],
  });

  static const int maxQuizzes = 3;

  void _openChallenges(BuildContext context, {int tab = 1}) {
    Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(
        builder: (_) => ChallengesScreen(initialTabIndex: tab),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleQuizzes = quizzes.take(maxQuizzes).toList();
    final hasChallenge = (upcomingChallenge?.title ?? '').trim().isNotEmpty;
    if (!hasChallenge && visibleQuizzes.isEmpty) return const SizedBox.shrink();

    final colors = context.rxColors;
    final textTheme = Theme.of(context).textTheme;
    final l10n = context.l10n;

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: RxSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l10n.homeLatestChallenges,
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: RxSpacing.s10),
          if (hasChallenge) ...[
            _ChallengeCard(
              challenge: upcomingChallenge!,
              onTap: () => _openChallenges(context, tab: 0),
            ),
            if (visibleQuizzes.isNotEmpty) const SizedBox(height: RxSpacing.s10),
          ],
          for (var i = 0; i < visibleQuizzes.length; i++) ...[
            if (i > 0) const SizedBox(height: RxSpacing.s8),
            _QuizRow(
              quiz: visibleQuizzes[i],
              onTap: () => _openChallenges(context),
            ),
          ],
        ],
      ),
    );
  }
}

class _ChallengeCard extends StatelessWidget {
  final UpcomingChallengeEntity challenge;
  final VoidCallback onTap;

  const _ChallengeCard({required this.challenge, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final startsOn = challenge.startDate == null
        ? null
        : l10n.quizOpensOn(
            Formatters.formatDate(challenge.startDate!, format: 'd MMM'),
          );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(RxRadii.card),
        child: Ink(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [Color(0xFF0B2A4A), Color(0xFF123E6B)],
            ),
            borderRadius: BorderRadius.circular(RxRadii.card),
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.all(RxSpacing.s12),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: const BoxDecoration(
                    color: Color(0xFF2FB8C9),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    LucideIcons.trophy,
                    size: 18,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: RxSpacing.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        challenge.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                        ),
                      ),
                      if (startsOn != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          startsOn,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.78),
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Icon(
                  context.chevronForward,
                  size: 16,
                  color: Colors.white.withValues(alpha: 0.8),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuizRow extends StatelessWidget {
  final UpcomingQuizEntity quiz;
  final VoidCallback onTap;

  const _QuizRow({required this.quiz, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.rxColors;
    final textTheme = Theme.of(context).textTheme;
    final l10n = context.l10n;

    final statusLabel = quiz.isOpen
        ? l10n.homeQuizOpen
        : (quiz.startDate == null
            ? l10n.quizComingSoon
            : l10n.quizOpensOn(
                Formatters.formatDate(quiz.startDate!, format: 'd MMM'),
              ));

    final meta = <String>[
      if (quiz.questionsCount > 0)
        l10n.questionsCountLabel(quiz.questionsCount),
      if (quiz.challengeMarksReward > 0)
        l10n.pointsPlusValue(quiz.challengeMarksReward),
      if ((quiz.productName ?? '').trim().isNotEmpty) quiz.productName!,
    ].join(' · ');

    return AppCardSurface(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: RxSpacing.s12,
            vertical: RxSpacing.s10,
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: colors.primarySoft,
                  borderRadius: RxRadii.borderBadge,
                ),
                child: Icon(
                  LucideIcons.helpCircle,
                  size: 17,
                  color: colors.primary,
                ),
              ),
              const SizedBox(width: RxSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      quiz.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colors.textPrimary,
                        height: 1.25,
                        fontSize: 13.5,
                      ),
                    ),
                    if (meta.isNotEmpty) ...[
                      const SizedBox(height: RxSpacing.s2),
                      Text(
                        meta,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.textSecondary,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: RxSpacing.s8),
              StatusBadge(
                label: statusLabel,
                variant: quiz.isOpen
                    ? StatusBadgeVariant.success
                    : StatusBadgeVariant.neutral,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
