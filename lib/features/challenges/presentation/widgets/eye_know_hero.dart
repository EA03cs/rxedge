import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../app/l10n/l10n.dart';
import '../../../../app/theme/theme.dart';
import '../../../../core/widgets/rx_network_image.dart';
import '../../domain/entities/challenges_entities.dart';
import '../controllers/eye_know_hero_provider.dart';
import '../screens/quick_quiz_screen.dart';

/// The quiz the hero is about: the open one the user has not done yet, else
/// the newest one the server returned.
QuickQuizEntity? pickHeroQuiz(List<QuickQuizEntity> quizzes) {
  for (final q in quizzes) {
    if (q.isOpen && !q.isCompleted) return q;
  }
  return quizzes.isEmpty ? null : quizzes.first;
}

String heroStatusLabel(AppLocalizations l10n, QuickQuizEntity? q) {
  if (q == null) return '-';
  if (q.isCompleted) return l10n.eyeKnowStatDone;
  if (q.isUpcoming) return l10n.eyeKnowStatSoon;
  if (q.isClosed) return l10n.eyeKnowStatMissed;
  return l10n.eyeKnowStatPending;
}

/// Eye-Know hero (Figma v2 frame 36-10): countdown ring + Start quiz,
/// stats tiles, quarterly badge. Every value comes from the server.
class EyeKnowHeader extends StatelessWidget {
  final List<QuickQuizEntity> quizzes;
  final EyeKnowStats? stats;

  const EyeKnowHeader({super.key, required this.quizzes, required this.stats});

  @override
  Widget build(BuildContext context) {
    final quiz = pickHeroQuiz(quizzes);
    final s = stats;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 12),
      child: Column(
        children: [
          _HeroCard(quiz: quiz),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  value: heroStatusLabel(context.l10n, quiz),
                  label: context.l10n.eyeKnowThisMonth,
                  serif: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatTile(
                  value: s?.creditsEarned.toString() ?? '-',
                  label: context.l10n.eyeKnowCreditsEarned,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatTile(
                  value: s?.achievements.toString() ?? '-',
                  label: context.l10n.eyeKnowAchievements,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _BadgeCard(badge: s?.quarterlyBadge),
          if (s != null) ...[
            const SizedBox(height: 10),
            _SubmissionsCard(submissions: s.submissions),
          ],
        ],
      ),
    );
  }
}

String heroMonthName(BuildContext context, QuickQuizEntity? q) {
  final d = q?.startDate ?? DateTime.now();
  return DateFormat.MMMM(Localizations.localeOf(context).toString()).format(d);
}

class _HeroCard extends StatelessWidget {
  final QuickQuizEntity? quiz;
  const _HeroCard({required this.quiz});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final q = quiz;
    final now = DateTime.now();
    DateTime? deadline;
    DateTime? windowStart;
    if (q != null) {
      deadline = q.endDate;
      windowStart = q.startDate;
      if (deadline == null &&
          windowStart != null &&
          q.completionWindowDays != null) {
        deadline = windowStart.add(Duration(days: q.completionWindowDays!));
      }
    }
    final open = q != null && q.isOpen && !q.isCompleted;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final left = (open && deadline != null)
        ? deadline.difference(now)
        : Duration.zero;
    final total = (deadline != null && windowStart != null)
        ? deadline.difference(windowStart)
        : Duration(days: q?.completionWindowDays ?? 3);
    final progress = (open && total.inMinutes > 0)
        ? (left.inMinutes / total.inMinutes).clamp(0.0, 1.0)
        : 0.0;

    String ringTop;
    String ringBottom;
    if (open && deadline != null) {
      final days = left.inDays;
      ringTop = days > 0
          ? l10n.eyeKnowDaysShort(days)
          : l10n.eyeKnowHoursShort(left.inHours);
      ringBottom = l10n.eyeKnowTimeLeft(
        days > 0
            ? l10n.eyeKnowHoursShort(left.inHours % 24)
            : l10n.eyeKnowMinutesShort(left.inMinutes % 60),
      );
    } else {
      ringTop = '-';
      ringBottom = q == null
          ? ''
          : (q.isCompleted
                ? l10n.eyeKnowRingDone
                : (q.isUpcoming
                      ? l10n.eyeKnowRingSoon
                      : l10n.eyeKnowRingClosed));
    }

    final parts = <String>[];
    if (q != null) {
      if (q.completionWindowDays != null) {
        parts.add(l10n.eyeKnowWindowDays(q.completionWindowDays!));
      }
      if (q.passingScore != null) {
        parts.add(l10n.eyeKnowPassMark(q.passingScore!));
      }
      parts.add(l10n.eyeKnowOneAttempt);
    }

    String buttonLabel = l10n.eyeKnowStartQuiz;
    if (q != null) {
      if (q.isCompleted) {
        buttonLabel = q.lastScore != null && q.lastMaxScore != null
            ? l10n.eyeKnowCompletedScore(q.lastScore!, q.lastMaxScore!)
            : l10n.eyeKnowCompleted;
      } else if (q.isUpcoming) {
        final d = q.startDate!;
        buttonLabel = l10n.eyeKnowOpensOn(
          DateFormat.MMMd(Localizations.localeOf(context).toString()).format(d),
        );
      } else if (q.isClosed) {
        buttonLabel = l10n.eyeKnowQuizClosed;
      }
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0C66B3), Color(0xFF00467F)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF005CA8).withValues(alpha: 0.25),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: q == null
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Center(
                child: Text(
                  l10n.eyeKnowHeroNoQuiz,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
            )
          : Column(
              children: [
                Row(
                  children: [
                    SizedBox(
                      width: 58,
                      height: 58,
                      child: CustomPaint(
                        painter: _RingPainter(progress),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                ringTop,
                                style: RxTypography.display(
                                  16,
                                  color: Colors.white,
                                  height: 1.0,
                                ),
                              ),
                              if (ringBottom.isNotEmpty)
                                Text(
                                  ringBottom,
                                  style: const TextStyle(
                                    color: Color(0xCCFFFFFF),
                                    fontSize: 8.5,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.eyeKnowQuestionsCount(q.displayQuestionCount),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            parts.join(' · '),
                            style: const TextStyle(
                              color: Color(0xCCFFFFFF),
                              fontSize: 11,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 42,
                  child: ElevatedButton(
                    onPressed: open
                        ? () => Navigator.of(context, rootNavigator: true)
                              .push<void>(
                                MaterialPageRoute(
                                  builder: (_) => QuickQuizScreen(quiz: q),
                                ),
                              )
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF005CA8),
                      disabledBackgroundColor: Colors.white.withValues(
                        alpha: 0.85,
                      ),
                      disabledForegroundColor: const Color(0xFF455C72),
                      elevation: 0,
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      buttonLabel,
                      style: DefaultTextStyle.of(context).style.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        // The button stays white in both modes, so the label
                        // must keep the brand blue in dark mode instead of
                        // the near-white default text color.
                        color: isDark
                            ? (open
                                ? const Color(0xFF005CA8)
                                : const Color(0xFF455C72))
                            : null,
                      ),
                    ),
                  ),
                ),
                if (open) ...[
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        LucideIcons.alertTriangle,
                        size: 11,
                        color: Color(0xCCFFFFFF),
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          l10n.eyeKnowNoRetakes,
                          style: const TextStyle(
                            color: Color(0xCCFFFFFF),
                            fontSize: 10.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  _RingPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final r = rect.deflate(3);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..color = Colors.white.withValues(alpha: 0.22);
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF7FDDF0);
    canvas.drawArc(r, 0, math.pi * 2, false, track);
    canvas.drawArc(r, -math.pi / 2, math.pi * 2 * progress, false, arc);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress;
}

class _StatTile extends StatelessWidget {
  final String value;
  final String label;
  final bool serif;
  const _StatTile({
    required this.value,
    required this.label,
    this.serif = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.rxColors;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: _cardDecoration(context, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: RxTypography.display(20, color: colors.primary),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 9.5, color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}

BoxDecoration _cardDecoration(BuildContext context, double radius) => BoxDecoration(
  color: context.rxColors.surface.withValues(alpha: 0.92),
  borderRadius: BorderRadius.circular(radius),
  border: Border.all(color: context.rxColors.border),
  boxShadow: [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.04),
      blurRadius: 10,
      offset: const Offset(0, 3),
    ),
  ],
);

class _BadgeCard extends StatelessWidget {
  final QuarterlyBadgeInfo? badge;
  const _BadgeCard({required this.badge});

  @override
  Widget build(BuildContext context) {
    final colors = context.rxColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final b = badge;
    final earned = b?.earned ?? false;
    final title = b == null ? context.l10n.eyeKnowBadgeAnnounced : b.title;
    final sub = b == null ? null : (b.criteria.isNotEmpty ? b.criteria : null);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _cardDecoration(context, 14),
      child: Row(
        children: [
          SizedBox(
            width: 46,
            height: 46,
            child: (b?.iconUrl != null && b!.iconUrl!.isNotEmpty)
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: ColorFiltered(
                      colorFilter: earned
                          ? const ColorFilter.mode(
                              Colors.transparent,
                              BlendMode.dst,
                            )
                          : const ColorFilter.matrix(<double>[
                              0.33,
                              0.33,
                              0.33,
                              0,
                              0,
                              0.33,
                              0.33,
                              0.33,
                              0,
                              0,
                              0.33,
                              0.33,
                              0.33,
                              0,
                              0,
                              0,
                              0,
                              0,
                              1,
                              0,
                            ]),
                      child: RxNetworkImage(
                        imageUrl: b.iconUrl,
                        fit: BoxFit.cover,
                      ),
                    ),
                  )
                : _HexIcon(earned: earned),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.eyeKnowQuarterlyBadge,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  sub == null ? title : '$title · $sub',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: colors.textSecondary,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            earned ? LucideIcons.checkCircle2 : LucideIcons.lock,
            size: 15,
            color: earned ? (isDark ? colors.success : const Color(0xFF1E8E5A)) : colors.textTertiary,
          ),
        ],
      ),
    );
  }
}

class _HexIcon extends StatelessWidget {
  final bool earned;
  const _HexIcon({required this.earned});

  @override
  Widget build(BuildContext context) {
    final colors = context.rxColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Icon(
      LucideIcons.hexagon,
      size: 40,
      color: earned ? colors.primary : (isDark ? colors.border : const Color(0xFFB8C4CF)),
    );
  }
}

class _SubmissionsCard extends StatelessWidget {
  final List<QuizSubmission> submissions;
  const _SubmissionsCard({required this.submissions});

  @override
  Widget build(BuildContext context) {
    final colors = context.rxColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
      decoration: _cardDecoration(context, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.eyeKnowMonthlySubmissions,
            style: TextStyle(
              fontSize: 9,
              letterSpacing: 0.6,
              fontWeight: FontWeight.w600,
              color: colors.textTertiary,
            ),
          ),
          const SizedBox(height: 8),
          if (submissions.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                context.l10n.eyeKnowNoSubmissions,
                style: TextStyle(fontSize: 12, color: colors.textSecondary),
              ),
            ),
          for (var i = 0; i < submissions.length; i++) ...[
            if (i > 0) Divider(height: 1, color: isDark ? colors.border : const Color(0xFFE6EEF5)),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          submissions[i].title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: RxTypography.display(
                            13,
                            color: colors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          context.l10n.eyeKnowCompleted,
                          style: TextStyle(
                            fontSize: 10,
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: submissions[i].passed
                          ? (isDark ? colors.successSoft : const Color(0xFFE3F5EC))
                          : (isDark ? colors.surfaceMuted : const Color(0xFFFCEBD9)),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${submissions[i].percentage}%',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: submissions[i].passed
                            ? (isDark ? colors.success : const Color(0xFF1E8E5A))
                            : (isDark ? colors.textTertiary : const Color(0xFFB4661B)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
