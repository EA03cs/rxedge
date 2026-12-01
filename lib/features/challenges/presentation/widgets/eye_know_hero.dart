import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../app/theme/theme.dart';
import '../../domain/entities/challenges_entities.dart';
import '../controllers/eye_know_hero_provider.dart';
import '../screens/quick_quiz_screen.dart';

const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// The quiz the hero is about: the open one the user has not done yet, else
/// the newest one the server returned.
QuickQuizEntity? pickHeroQuiz(List<QuickQuizEntity> quizzes) {
  for (final q in quizzes) {
    if (q.isOpen && !q.isCompleted) return q;
  }
  return quizzes.isEmpty ? null : quizzes.first;
}

String heroStatusLabel(QuickQuizEntity? q) {
  if (q == null) return '-';
  if (q.isCompleted) return 'Done';
  if (q.isUpcoming) return 'Soon';
  if (q.isClosed) return 'Missed';
  return 'Pending';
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
                  value: heroStatusLabel(quiz),
                  label: 'This month',
                  serif: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatTile(
                  value: s?.creditsEarned.toString() ?? '-',
                  label: 'Credits earned',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatTile(
                  value: s?.achievements.toString() ?? '-',
                  label: 'Achievements',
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

String heroMonthName(QuickQuizEntity? q) {
  final d = q?.startDate ?? DateTime.now();
  return _months[d.month - 1];
}

class _HeroCard extends StatelessWidget {
  final QuickQuizEntity? quiz;
  const _HeroCard({required this.quiz});

  @override
  Widget build(BuildContext context) {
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
      ringTop = days > 0 ? '${days}d' : '${left.inHours}h';
      ringBottom =
          '${days > 0 ? left.inHours % 24 : left.inMinutes % 60}${days > 0 ? 'h' : 'm'} left';
    } else {
      ringTop = '-';
      ringBottom = q == null
          ? ''
          : (q.isCompleted ? 'done' : (q.isUpcoming ? 'soon' : 'closed'));
    }

    final parts = <String>[];
    if (q != null) {
      if (q.completionWindowDays != null)
        parts.add('${q.completionWindowDays}-day window');
      if (q.passingScore != null) parts.add('pass mark ${q.passingScore}%');
      parts.add('one attempt');
    }

    String buttonLabel = 'Start the quiz';
    if (q != null) {
      if (q.isCompleted) {
        buttonLabel = q.lastScore != null && q.lastMaxScore != null
            ? 'Completed · ${q.lastScore}/${q.lastMaxScore}'
            : 'Completed';
      } else if (q.isUpcoming) {
        final d = q.startDate!;
        buttonLabel = 'Opens ${_months[d.month - 1].substring(0, 3)} ${d.day}';
      } else if (q.isClosed) {
        buttonLabel = 'Quiz closed';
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
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: Center(
                child: Text(
                  'No quiz this month yet',
                  style: TextStyle(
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
                            '${q.displayQuestionCount} ${q.displayQuestionCount == 1 ? 'question' : 'questions'}',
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
                      ),
                    ),
                  ),
                ),
                if (open) ...[
                  const SizedBox(height: 10),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        LucideIcons.alertTriangle,
                        size: 11,
                        color: Color(0xCCFFFFFF),
                      ),
                      SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          'No retakes. Answer everything before you leave.',
                          style: TextStyle(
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
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: _cardDecoration(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: RxTypography.display(20, color: const Color(0xFF005CA8)),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 9.5, color: Color(0xFF455C72)),
          ),
        ],
      ),
    );
  }
}

BoxDecoration _cardDecoration(double radius) => BoxDecoration(
  color: Colors.white.withValues(alpha: 0.92),
  borderRadius: BorderRadius.circular(radius),
  border: Border.all(color: const Color(0xFFD4E2EE)),
  boxShadow: [
    BoxShadow(
      color: const Color(0xFF142433).withValues(alpha: 0.04),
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
    final b = badge;
    final earned = b?.earned ?? false;
    final title = b == null ? 'Title and criteria will be announced' : b.title;
    final sub = b == null ? null : (b.criteria.isNotEmpty ? b.criteria : null);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _cardDecoration(14),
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
                      child: Image.network(
                        b.iconUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            const _HexIcon(earned: false),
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
                const Text(
                  'Quarterly badge',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF142433),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  sub == null ? title : '$title · $sub',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF455C72),
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            earned ? LucideIcons.checkCircle2 : LucideIcons.lock,
            size: 15,
            color: earned ? const Color(0xFF1E8E5A) : const Color(0xFF8A9BAC),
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
  Widget build(BuildContext context) => Icon(
    LucideIcons.hexagon,
    size: 40,
    color: earned ? const Color(0xFF005CA8) : const Color(0xFFB8C4CF),
  );
}

class _SubmissionsCard extends StatelessWidget {
  final List<QuizSubmission> submissions;
  const _SubmissionsCard({required this.submissions});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
      decoration: _cardDecoration(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('MONTHLY SUBMISSIONS',
              style: TextStyle(
                  fontSize: 9,
                  letterSpacing: 0.6,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF8A9BAC))),
          const SizedBox(height: 8),
          if (submissions.isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text('No submissions yet',
                  style: TextStyle(fontSize: 12, color: Color(0xFF455C72))),
            ),
          for (var i = 0; i < submissions.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: Color(0xFFE6EEF5)),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(submissions[i].title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: RxTypography.display(13, color: const Color(0xFF142433))),
                        const SizedBox(height: 1),
                        const Text('Completed',
                            style: TextStyle(fontSize: 10, color: Color(0xFF455C72))),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: submissions[i].passed
                          ? const Color(0xFFE3F5EC)
                          : const Color(0xFFFCEBD9),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text('${submissions[i].percentage}%',
                        style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: submissions[i].passed
                                ? const Color(0xFF1E8E5A)
                                : const Color(0xFFB4661B))),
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
