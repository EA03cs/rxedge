import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../app/l10n/l10n.dart';
import '../../../../app/theme/theme.dart';
import '../../../../core/error/failure_message_mapper.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../learn/presentation/controllers/learn_controller.dart';
import '../../data/repositories/challenges_repository_impl.dart';
import '../../domain/entities/challenges_entities.dart';
import '../controllers/challenges_controller.dart';

/// Quick Quiz Interactive Flow
///
/// Features:
/// - One question per screen
/// - Thin progress bar at top
/// - Large full-width touch options (12dp radius, hairline border)
/// - Immediate right/wrong feedback with one-line clinical explanation
/// - Result screen: score, points earned, time, and 2 actions (Review mistakes, Back to learning)
/// - Single subtle celebration on high scores only (NO confetti spam, restrained professional aesthetic)
class QuickQuizScreen extends ConsumerStatefulWidget {
  final QuickQuizEntity quiz;
  final QuizSubmissionResultEntity? initialReviewResult;

  /// Opens [initialReviewResult] on the score summary instead of the review.
  final bool showSummaryFirst;

  const QuickQuizScreen({
    super.key,
    required this.quiz,
    this.initialReviewResult,
    this.showSummaryFirst = false,
  });

  @override
  ConsumerState<QuickQuizScreen> createState() => _QuickQuizScreenState();
}

enum QuizBreakdownFilter { all, incorrectOnly, correctOnly }

class _QuestionEvaluationData {
  final int index;
  final QuizQuestionEntity question;
  final int chosenIndex;
  final String? selectedAnswerText;
  final int correctIndex;
  final String? correctAnswerText;
  final bool isCorrect;
  final String explanation;

  const _QuestionEvaluationData({
    required this.index,
    required this.question,
    required this.chosenIndex,
    required this.selectedAnswerText,
    required this.correctIndex,
    required this.correctAnswerText,
    required this.isCorrect,
    required this.explanation,
  });
}

class _QuickQuizScreenState extends ConsumerState<QuickQuizScreen> {
  late QuickQuizEntity _quiz;
  bool _isLoadingQuiz = false;
  String? _loadError;

  int _currentIndex = 0;
  int? _selectedOptionIndex;
  bool _isAnswerSubmitted = false;
  bool _isSubmitting = false;
  String? _submitError;
  final Map<int, int> _userAnswers = {}; // questionIndex -> selectedOptionIndex
  QuizSubmissionResultEntity? _serverResult;

  late final Stopwatch _stopwatch;
  Timer? _ticker;
  bool _isFinished = false;
  QuizBreakdownFilter _breakdownFilter = QuizBreakdownFilter.all;
  bool _showReview = false;
  bool _reviewIsRoot = false;

  QuizBreakdownFilter _defaultFilter(QuizSubmissionResultEntity r) =>
      r.answers.any((a) => !a.isCorrect)
      ? QuizBreakdownFilter.incorrectOnly
      : QuizBreakdownFilter.all;

  @override
  void initState() {
    super.initState();
    _quiz = widget.quiz;
    _stopwatch = Stopwatch();
    final review = widget.initialReviewResult;
    if (review != null) {
      _serverResult = review;
      _isFinished = true;
      _showReview = !widget.showSummaryFirst;
      _reviewIsRoot = !widget.showSummaryFirst;
      _breakdownFilter = _defaultFilter(review);
      for (int i = 0; i < _quiz.questions.length; i++) {
        final q = _quiz.questions[i];
        final match = review.answers.where((a) => a.questionId == q.id);
        if (match.isNotEmpty) {
          final selId = match.first.selectedOptionId;
          final selText = match.first.selectedOptionText;
          var idx = selId != null ? q.optionIds.indexOf(selId) : -1;
          if (idx < 0 && selText != null) {
            idx = q.options.indexOf(selText);
          }
          if (idx >= 0) {
            _userAnswers[i] = idx;
          }
        }
      }
      return;
    }
    if (_quiz.isCompleted) {
      _isLoadingQuiz = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadCompletedAttemptReview();
      });
      return;
    }
    if (_quiz.questions.isEmpty) {
      _loadQuizQuestions();
    } else {
      _startTimer();
    }
  }

  void _startTimer() {
    _stopwatch.start();
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && !_isFinished) setState(() {});
    });
  }

  Future<void> _loadQuizQuestions() async {
    setState(() {
      _isLoadingQuiz = true;
      _loadError = null;
    });

    final result = await ref
        .read(challengesRepositoryProvider)
        .getQuizById(_quiz.id);
    if (!mounted) return;

    result.when(
      success: (loadedQuiz) {
        if (loadedQuiz.isCompleted && widget.initialReviewResult == null) {
          _quiz = loadedQuiz;
          unawaited(_loadCompletedAttemptReview());
          return;
        }
        setState(() {
          _quiz = loadedQuiz;
          _isLoadingQuiz = false;
        });
        if (loadedQuiz.questions.isNotEmpty) {
          _startTimer();
        }
      },
      failure: (failure) {
        setState(() {
          _isLoadingQuiz = false;
          _loadError = FailureMessageMapper.map(context, failure);
        });
      },
    );
  }

  Future<void> _loadCompletedAttemptReview() async {
    if (!mounted) return;
    setState(() {
      _isLoadingQuiz = true;
      _loadError = null;
    });

    final res = await ref
        .read(challengesRepositoryProvider)
        .getQuizAttemptReview(_quiz.id);
    if (!mounted) return;

    res.when(
      success: (review) {
        _stopwatch.stop();
        _ticker?.cancel();
        setState(() {
          _quiz = _quiz.copyWith(isCompleted: true);
          _serverResult = review;
          _isFinished = true;
          _showReview = true;
          _reviewIsRoot = true;
          _breakdownFilter = _defaultFilter(review);
          _isLoadingQuiz = false;
          _isSubmitting = false;
        });
      },
      failure: (f) {
        setState(() {
          _isLoadingQuiz = false;
          _isSubmitting = false;
          _loadError = FailureMessageMapper.map(context, f);
        });
      },
    );
  }

  bool _isConflictFailure(Failure failure) {
    if (failure is ServerFailure && failure.statusCode == 409) {
      return true;
    }
    final msg = (failure.debugMessage ?? failure.toString()).toLowerCase();
    return msg.contains('already completed') ||
        msg.contains('single attempt') ||
        msg.contains('already attempted') ||
        msg.contains('attempt_already_exists') ||
        msg.contains('409');
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _stopwatch.stop();
    super.dispose();
  }

  void _onOptionSelected(int optionIndex) {
    final currentQuestion = _quiz.questions[_currentIndex];
    if (!currentQuestion.isServerEvaluated && _isAnswerSubmitted) return;
    if (_isSubmitting) return;

    HapticFeedback.selectionClick();

    setState(() {
      _selectedOptionIndex = optionIndex;
      _userAnswers[_currentIndex] = optionIndex;
      if (!currentQuestion.isServerEvaluated) {
        _isAnswerSubmitted = true;
      }
    });
  }

  void _onNext() {
    if (_currentIndex < _quiz.questions.length - 1) {
      setState(() {
        _currentIndex++;
        _selectedOptionIndex = _userAnswers[_currentIndex];
        _isAnswerSubmitted = false;
      });
    } else {
      _finishQuiz();
    }
  }

  void _onBack() {
    if (_currentIndex == 0 || _isSubmitting) return;
    setState(() {
      _currentIndex--;
      _selectedOptionIndex = _userAnswers[_currentIndex];
      _isAnswerSubmitted =
          _selectedOptionIndex != null &&
          !_quiz.questions[_currentIndex].isServerEvaluated;
    });
  }

  Future<void> _finishQuiz() async {
    if (_isSubmitting || _quiz.questions.isEmpty) return;

    // A question was left unanswered: say so and jump to it instead of doing nothing.
    for (int i = 0; i < _quiz.questions.length; i++) {
      if (_userAnswers[i] == null) {
        setState(() {
          _currentIndex = i;
          _selectedOptionIndex = null;
          _isAnswerSubmitted = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.quizAnswerAllQuestions)),
        );
        return;
      }
    }

    _stopwatch.stop();
    _ticker?.cancel();

    final payload = <Map<String, String>>[];
    for (int i = 0; i < _quiz.questions.length; i++) {
      final q = _quiz.questions[i];
      final selectedIdx = _userAnswers[i];
      if (selectedIdx == null) return;
      final selectedOptionId = selectedIdx < q.optionIds.length
          ? q.optionIds[selectedIdx]
          : (selectedIdx < q.options.length
                ? q.options[selectedIdx]
                : '$selectedIdx');
      payload.add({'questionId': q.id, 'selectedOptionId': selectedOptionId});
    }

    setState(() {
      _isSubmitting = true;
    });

    final res = await ref
        .read(challengesControllerProvider.notifier)
        .submitServerQuiz(quizId: _quiz.id, answers: payload);

    if (!mounted) return;
    await res.when<Future<void>>(
      success: (evalResult) async {
        _stopwatch.stop();
        _ticker?.cancel();

        final updatedQuestions = _quiz.questions.map((q) {
          final match = evalResult.answers.where((a) => a.questionId == q.id);
          if (match.isEmpty) return q;
          final a = match.first;
          var resolvedCorrectIdx = a.correctOptionId != null
              ? q.optionIds.indexOf(a.correctOptionId!)
              : -1;
          if (resolvedCorrectIdx < 0 && a.correctOptionText != null) {
            resolvedCorrectIdx = q.options.indexOf(a.correctOptionText!);
          }
          return q.copyWith(
            correctOptionIndex: resolvedCorrectIdx,
            explanation: a.explanation ?? q.explanation,
          );
        }).toList();

        if (evalResult.isPassed) {
          unawaited(HapticFeedback.mediumImpact());
          final lid = _quiz.lessonId;
          if (lid != null && lid.isNotEmpty) {
            unawaited(
              ref
                  .read(learnControllerProvider.notifier)
                  .markLessonCompleted(lid),
            );
          }
        }

        setState(() {
          _quiz = _quiz.copyWith(
            isCompleted: true,
            questions: updatedQuestions,
          );
          _serverResult = evalResult;
          _isSubmitting = false;
          _submitError = null;
          _isFinished = true;
        });
      },
      failure: (failure) async {
        final isConflict = _isConflictFailure(failure);
        if (isConflict) {
          try {
            unawaited(
              ref.read(challengesControllerProvider.notifier).refresh(),
            );
          } catch (_) {}
          try {
            final reviewRes = await ref
                .read(challengesRepositoryProvider)
                .getQuizAttemptReview(_quiz.id);
            if (!mounted) return;
            var recovered = false;
            reviewRes.when(
              success: (review) {
                recovered = true;
                _stopwatch.stop();
                _ticker?.cancel();
                setState(() {
                  _quiz = _quiz.copyWith(isCompleted: true);
                  _serverResult = review;
                  _isFinished = true;
                  _showReview = true;
                  _reviewIsRoot = true;
                  _breakdownFilter = _defaultFilter(review);
                  _isSubmitting = false;
                  _submitError = null;
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'You have already attempted this quiz. Retakes are not permitted per challenge policy.',
                    ),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              failure: (_) {},
            );
            if (recovered) return;
          } catch (_) {}

          if (!mounted) return;
          setState(() {
            _isSubmitting = false;
            _submitError = null;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'You have already attempted this quiz. Retakes are not permitted per challenge policy.',
              ),
              behavior: SnackBarBehavior.floating,
            ),
          );
          return;
        }

        if (!mounted) return;
        final errorText = FailureMessageMapper.map(context, failure);
        final failStr = (failure.debugMessage ?? failure.toString());
        final isWindowClosed = failStr.contains('QUIZ_WINDOW_CLOSED');
        final isNotStarted = failStr.contains('QUIZ_NOT_STARTED');

        String message = errorText;
        if (isWindowClosed) {
          message = 'This quiz is closed as the completion window has ended.';
        } else if (isNotStarted) {
          message =
              'This quiz has not started yet. Please check back on the start date.';
        }

        setState(() {
          _isSubmitting = false;
          _submitError = message;
          _isFinished = false;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isFinished && _serverResult != null) {
      return _showReview
          ? _buildReviewScreen(context)
          : _buildResultScreen(context);
    }

    if (_submitError != null) {
      final colors = context.rxColors;
      final textTheme = Theme.of(context).textTheme;
      return AppScaffold(
        appBar: AppBar(
          title: Text(
            _quiz.title,
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            IconButton(
              icon: const Icon(LucideIcons.x, size: 20.0),
              onPressed: () => Navigator.of(context).pop(),
            ),
            const SizedBox(width: RxSpacing.s8),
          ],
        ),
        body: _isSubmitting
            ? const Center(child: CircularProgressIndicator())
            : ErrorState(
                title: _quiz.title,
                description: _submitError!,
                retryText: context.l10n.retry,
                onRetry: _finishQuiz,
              ),
      );
    }

    if (_isLoadingQuiz || _loadError != null || _quiz.questions.isEmpty) {
      final colors = context.rxColors;
      final textTheme = Theme.of(context).textTheme;
      return AppScaffold(
        appBar: AppBar(
          title: Text(
            _quiz.title,
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        body: Center(
          child: _isLoadingQuiz
              ? const CircularProgressIndicator()
              : Padding(
                  padding: const EdgeInsetsDirectional.all(RxSpacing.s24),
                  child: EmptyState(
                    icon: LucideIcons.helpCircle,
                    title: _quiz.title,
                    description: _loadError ?? '',
                    actionText: context.l10n.retry,
                    onAction: _loadQuizQuestions,
                  ),
                ),
        ),
      );
    }

    return _buildQuestionScreen(context);
  }

  Widget _buildQuestionScreen(BuildContext context) {
    final colors = context.rxColors;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final currentQuestion = _quiz.questions[_currentIndex];
    final totalQuestions = _quiz.questions.length;
    final progress = (_currentIndex + 1) / totalQuestions;

    return AppScaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: RxSpacing.s16,
        title: Row(
          children: [
            // v2 Clear Sight: round close pill, thick progress, n/N counter
            InkWell(
              onTap: () {
                // Leaving mid-submit would drop an attempt the server may
                // already have accepted.
                if (_isSubmitting) return;
                Navigator.of(context).pop();
              },
              customBorder: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14.0),
              ),
              child: Container(
                width: 38.0,
                height: 38.0,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(14.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 10.0,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Icon(
                  LucideIcons.x,
                  size: 18.0,
                  color: colors.primaryPressed,
                ),
              ),
            ),
            const SizedBox(width: RxSpacing.s12),
            Expanded(
              child: ProgressBar(
                value: progress,
                height: 7.0,
                color: colors.primary,
              ),
            ),
            const SizedBox(width: RxSpacing.s12),
            Text(
              '${_currentIndex + 1}/$totalQuestions',
              style: textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.textSecondary,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Hold the system back gesture while the attempt is being graded.
          PopScope(canPop: !_isSubmitting, child: const SizedBox.shrink()),
          // Question Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsetsDirectional.all(RxSpacing.s20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // v2 Clear Sight: quiz chip + pass mark
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: RxSpacing.s10,
                            vertical: 4.0,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.08)
                                : Colors.white.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(999.0),
                          ),
                          child: Text(
                            _quiz.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? colors.textSecondary
                                  : colors.primary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: RxSpacing.s8),
                      if (_quiz.passingScore != null)
                        Text(
                          context.l10n.quizPassMark(_quiz.passingScore!),
                          style: textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: colors.textTertiary,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: RxSpacing.s12),
                  Text(
                    currentQuestion.question,
                    style: RxTypography.display(
                      19.0,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: RxSpacing.s24),

                  // Answer Options
                  ...currentQuestion.options.asMap().entries.map((entry) {
                    final index = entry.key;
                    final optionText = entry.value;

                    return _buildOptionTile(
                      context: context,
                      index: index,
                      optionText: optionText,
                      correctIndex: currentQuestion.correctOptionIndex,
                    );
                  }),
                  const SizedBox(height: RxSpacing.s16),

                  // Immediate Right/Wrong Feedback with One-Line Explanation (local quizzes)
                  if (_isAnswerSubmitted) ...[
                    _buildFeedbackBox(context, currentQuestion),
                    const SizedBox(height: RxSpacing.s20),
                  ],
                  const SizedBox(height: RxSpacing.s24),
                ],
              ),
            ),
          ),
          // v2 Clear Sight sticky footer: Back + Next
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              16.0,
              8.0,
              16.0,
              16.0,
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 96.0,
                  child: _pillButton(
                    context,
                    text: context.l10n.quizBackButton,
                    primary: false,
                    onPressed: _currentIndex == 0
                        ? () => Navigator.of(context).pop()
                        : _onBack,
                  ),
                ),
                const SizedBox(width: 12.0),
                Expanded(
                  child: Opacity(
                    opacity:
                        (_isAnswerSubmitted ||
                            (currentQuestion.isServerEvaluated &&
                                _selectedOptionIndex != null))
                        ? 1.0
                        : 0.45,
                    child: _pillButton(
                      context,
                      text: _currentIndex < totalQuestions - 1
                          ? context.l10n.next
                          : context.l10n.quizFinishButton,
                      primary: true,
                      onPressed:
                          (_isSubmitting ||
                              !(_isAnswerSubmitted ||
                                  (currentQuestion.isServerEvaluated &&
                                      _selectedOptionIndex != null)))
                          ? () {}
                          : _onNext,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOptionTile({
    required BuildContext context,
    required int index,
    required String optionText,
    required int correctIndex,
  }) {
    final colors = context.rxColors;
    final textTheme = Theme.of(context).textTheme;

    final isSelected = _selectedOptionIndex == index;
    final isCorrect = index == correctIndex;

    final selectedPending = isSelected && !_isAnswerSubmitted;
    Color bg = selectedPending ? colors.primary : colors.surface;
    Color border = selectedPending ? colors.primary : Colors.transparent;
    Color text = selectedPending ? Colors.white : colors.textPrimary;
    Widget? trailingIcon;

    if (_isAnswerSubmitted) {
      if (isCorrect) {
        bg = colors.successSoft;
        border = colors.success;
        text = colors.textPrimary;
        trailingIcon = Icon(
          LucideIcons.checkCircle2,
          size: 18.0,
          color: colors.success,
        );
      } else if (isSelected && !isCorrect) {
        bg = colors.errorSoft;
        border = colors.error;
        text = colors.textPrimary;
        trailingIcon = Icon(
          LucideIcons.xCircle,
          size: 18.0,
          color: colors.error,
        );
      } else {
        bg = colors.surfaceMuted;
        text = colors.textTertiary;
      }
    }

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: RxSpacing.s12),
      child: InkWell(
        onTap: _isAnswerSubmitted ? null : () => _onOptionSelected(index),
        borderRadius: RxRadii.borderCard,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: RxSpacing.s16,
            vertical: 13.0,
          ),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: RxRadii.borderCard,
            border: Border.all(
              color: border,
              width: RxShadows.hairlineBorderWidth,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 22.0,
                height: 22.0,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selectedPending ? Colors.white : Colors.transparent,
                  shape: BoxShape.circle,
                  border: selectedPending
                      ? null
                      : Border.all(color: colors.border, width: 1.5),
                ),
                child: selectedPending
                    ? Icon(LucideIcons.check, size: 14.0, color: colors.primary)
                    : null,
              ),
              const SizedBox(width: RxSpacing.s12),
              Expanded(
                child: Text(
                  optionText,
                  style: textTheme.bodyMedium?.copyWith(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: text,
                    height: 1.4,
                  ),
                ),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: RxSpacing.s8),
                trailingIcon,
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeedbackBox(BuildContext context, QuizQuestionEntity question) {
    final l10n = context.l10n;
    final colors = context.rxColors;
    final textTheme = Theme.of(context).textTheme;

    final isCorrect = _selectedOptionIndex == question.correctOptionIndex;

    return Container(
      width: double.infinity,
      padding: const EdgeInsetsDirectional.all(RxSpacing.s14),
      decoration: BoxDecoration(
        color: isCorrect ? colors.successSoft : colors.primarySoft,
        borderRadius: RxRadii.borderCard,
        border: Border.all(
          color: isCorrect
              ? colors.success.withValues(alpha: 0.3)
              : colors.primary.withValues(alpha: 0.3),
          width: RxShadows.hairlineBorderWidth,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isCorrect ? LucideIcons.check : LucideIcons.info,
            size: 16.0,
            color: isCorrect ? colors.success : colors.primary,
          ),
          const SizedBox(width: RxSpacing.s10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isCorrect
                      ? l10n.correctRecallLabel
                      : l10n.clinicalRationaleLabel,
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: isCorrect ? colors.success : colors.primary,
                  ),
                ),
                const SizedBox(height: 2.0),
                Text(
                  question.explanation,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textPrimary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static const Color _green = Color(0xFF2DAE86);
  static const Color _red = Color(0xFFE8444F);

  Widget _pillButton(
    BuildContext context, {
    required String text,
    required bool primary,
    required VoidCallback onPressed,
  }) {
    final colors = context.rxColors;
    return SizedBox(
      width: double.infinity,
      height: 48.0,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: primary
              ? const LinearGradient(
                  colors: [Color(0xFF1E7FD0), Color(0xFF005CA8)],
                )
              : null,
          color: primary ? null : colors.surface.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(24.0),
          border: primary ? null : Border.all(color: colors.border, width: 1.0),
          boxShadow: primary
              ? [
                  BoxShadow(
                    color: colors.primary.withValues(alpha: 0.28),
                    blurRadius: 14.0,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(24.0),
            onTap: onPressed,
            child: Center(
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 14.0,
                  fontWeight: FontWeight.w700,
                  color: primary ? Colors.white : colors.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _scoreChip(String text, Color color, {Color? background}) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 14.0,
        vertical: 7.0,
      ),
      decoration: BoxDecoration(
        color: background ?? Colors.white.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(999.0),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }

  Widget _resultStatusSquare(
    BuildContext context,
    bool ok, {
    double size = 33.0,
  }) {
    final colors = context.rxColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final greenOk = isDark ? colors.success : _green;
    final redBad = isDark ? colors.error : _red;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: ok ? greenOk : redBad,
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(
        ok ? LucideIcons.check : LucideIcons.x,
        size: size * 0.5,
        color: Colors.white,
      ),
    );
  }

  Widget _buildResultScreen(BuildContext context) {
    final colors = context.rxColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final greenOk = isDark ? colors.success : _green;
    final l10n = context.l10n;
    final serverResult = _serverResult!;
    final evaluations = _allEvaluations(l10n);

    final hasEvaluatedAnswers = serverResult.answers.isNotEmpty;
    final total = hasEvaluatedAnswers
        ? serverResult.answers.length
        : _quiz.questions.length;
    final score = hasEvaluatedAnswers
        ? serverResult.answers.where((a) => a.isCorrect).length
        : (total > 0
              ? ((serverResult.scorePercentage / 100.0) * total).round()
              : 0);
    final percent = (serverResult.scorePercentage / 100.0).clamp(0.0, 1.0);
    final passed = serverResult.isPassed;
    final pointsEarned = serverResult.pointsAwarded;
    final incorrectCount = evaluations.where((e) => !e.isCorrect).length;
    final passMark = serverResult.passingScore;

    return AppScaffold(
      body: CustomScrollView(
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                16.0,
                24.0,
                16.0,
                20.0,
              ),
              child: Column(
                children: [
                  // Badge, score and headline
                  _ResultBadge(passed: passed),
                  const SizedBox(height: 10.0),
                  Text(
                    '${(percent * 100).toInt()}%',
                    style: RxTypography.display(
                      44.0,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2.0),
                  Text(
                    passed
                        ? context.l10n.quizPassed
                        : context.l10n.quizNotPassedYet,
                    style: RxTypography.display(
                      26.0,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6.0),
                  Text(
                    context.l10n.quizScoreSummary(score, total),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14.0,
                      fontWeight: FontWeight.w500,
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 18.0),
                  Wrap(
                    spacing: 10.0,
                    runSpacing: 8.0,
                    alignment: WrapAlignment.center,
                    children: [
                      _scoreChip(
                        pointsEarned > 0
                            ? context.l10n.quizCreditsEarned(pointsEarned)
                            : (passed
                                  ? context.l10n.quizCreditsClaimed
                                  : context.l10n.quizCreditsNone),
                        pointsEarned > 0 ? greenOk : colors.textSecondary,
                        background: isDark
                            ? (pointsEarned > 0
                                  ? colors.successSoft
                                  : Colors.white.withValues(alpha: 0.08))
                            : null,
                      ),
                      _scoreChip(
                        context.l10n.quizPassMark(passMark),
                        isDark ? colors.textSecondary : colors.primary,
                        background: isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 22.0),

                  // Your answers
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      16.0,
                      14.0,
                      16.0,
                      6.0,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(20.0),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 18.0,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.l10n.quizYourAnswersHeader,
                          style: TextStyle(
                            fontSize: 11.0,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.1,
                            color: colors.textTertiary,
                          ),
                        ),
                        const SizedBox(height: 6.0),
                        for (int i = 0; i < evaluations.length; i++) ...[
                          if (i > 0)
                            Divider(
                              height: 1.0,
                              thickness: 1.0,
                              color: isDark
                                  ? colors.border
                                  : const Color(0xFFE6EEF5),
                            ),
                          InkWell(
                            onTap: () => setState(() {
                              _breakdownFilter = QuizBreakdownFilter.all;
                              _showReview = true;
                            }),
                            child: Padding(
                              padding: const EdgeInsetsDirectional.symmetric(
                                vertical: 8.5,
                              ),
                              child: Row(
                                children: [
                                  _resultStatusSquare(
                                    context,
                                    evaluations[i].isCorrect,
                                  ),
                                  const SizedBox(width: 14.0),
                                  Expanded(
                                    child: Text(
                                      evaluations[i].question.question,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color: colors.textPrimary,
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    Directionality.of(context) ==
                                            TextDirection.rtl
                                        ? LucideIcons.chevronLeft
                                        : LucideIcons.chevronRight,
                                    size: 18.0,
                                    color: colors.textTertiary,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const Spacer(),
                  const SizedBox(height: 20.0),
                  _pillButton(
                    context,
                    text: incorrectCount > 0
                        ? context.l10n.quizReviewIncorrectAnswers
                        : context.l10n.quizReviewAnswers,
                    primary: false,
                    onPressed: () => setState(() {
                      _breakdownFilter = incorrectCount > 0
                          ? QuizBreakdownFilter.incorrectOnly
                          : QuizBreakdownFilter.all;
                      _showReview = true;
                    }),
                  ),
                  const SizedBox(height: 10.0),
                  _pillButton(
                    context,
                    text: context.l10n.quizBackToDashboard,
                    primary: true,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  _QuestionEvaluationData _evaluateQuestion(int i) {
    final q = _quiz.questions[i];
    final chosenIndex = _userAnswers[i] ?? -1;

    QuizAnswerEvaluationEntity? evalMatch;
    if (_serverResult != null) {
      final matches = _serverResult!.answers.where((a) => a.questionId == q.id);
      if (matches.isNotEmpty) {
        evalMatch = matches.first;
      }
    }

    final selectedAnswerText =
        (chosenIndex >= 0 && chosenIndex < q.options.length)
        ? q.options[chosenIndex]
        : evalMatch?.selectedOptionText;

    final bool isCorrect = evalMatch?.isCorrect ?? false;

    var correctIndex = -1;
    if (evalMatch != null) {
      if (evalMatch.correctOptionId != null && q.optionIds.isNotEmpty) {
        correctIndex = q.optionIds.indexOf(evalMatch.correctOptionId!);
      }
      if (correctIndex < 0 && evalMatch.correctOptionText != null) {
        correctIndex = q.options.indexOf(evalMatch.correctOptionText!);
      }
    }

    String? correctAnswerText;
    if (correctIndex >= 0 && correctIndex < q.options.length) {
      correctAnswerText = q.options[correctIndex];
    } else if (evalMatch?.correctOptionText != null &&
        evalMatch!.correctOptionText!.isNotEmpty) {
      correctAnswerText = evalMatch.correctOptionText;
    }

    final explanation = (evalMatch?.explanation?.trim().isNotEmpty == true)
        ? evalMatch!.explanation!.trim()
        : q.explanation.trim();

    return _QuestionEvaluationData(
      index: i,
      question: q,
      chosenIndex: chosenIndex,
      selectedAnswerText: selectedAnswerText,
      correctIndex: correctIndex,
      correctAnswerText: correctAnswerText,
      isCorrect: isCorrect,
      explanation: explanation,
    );
  }

  List<_QuestionEvaluationData> _allEvaluations(AppLocalizations l10n) {
    return _quiz.questions.isNotEmpty
        ? List.generate(_quiz.questions.length, (i) => _evaluateQuestion(i))
        : [
            for (int i = 0; i < (_serverResult?.answers.length ?? 0); i++)
              _QuestionEvaluationData(
                index: i,
                question: QuizQuestionEntity(
                  id: _serverResult!.answers[i].questionId,
                  question:
                      _serverResult!.answers[i].questionText
                              ?.trim()
                              .isNotEmpty ==
                          true
                      ? _serverResult!.answers[i].questionText!
                      : l10n.questionNumber(i + 1),
                  options: const [],
                  correctOptionIndex: -1,
                  explanation: _serverResult!.answers[i].explanation ?? '',
                ),
                chosenIndex: -1,
                selectedAnswerText:
                    _serverResult!.answers[i].selectedOptionText,
                correctIndex: -1,
                correctAnswerText: _serverResult!.answers[i].correctOptionText,
                isCorrect: _serverResult!.answers[i].isCorrect,
                explanation: _serverResult!.answers[i].explanation ?? '',
              ),
          ];
  }

  Widget _buildReviewScreen(BuildContext context) {
    final colors = context.rxColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final greenOk = isDark ? colors.success : const Color(0xFF22A47C);
    final l10n = context.l10n;
    final serverResult = _serverResult!;
    final evaluations = _allEvaluations(l10n);
    final totalCount = evaluations.length;
    final incorrectCount = evaluations.where((e) => !e.isCorrect).length;
    final correctCount = totalCount - incorrectCount;
    final displayed = switch (_breakdownFilter) {
      QuizBreakdownFilter.incorrectOnly =>
        evaluations.where((e) => !e.isCorrect).toList(),
      QuizBreakdownFilter.correctOnly =>
        evaluations.where((e) => e.isCorrect).toList(),
      QuizBreakdownFilter.all => evaluations,
    };
    final passMark = serverResult.passingScore;

    Widget tab(String label, QuizBreakdownFilter f) {
      final selected = _breakdownFilter == f;
      return Padding(
        padding: const EdgeInsetsDirectional.only(end: 8.0),
        child: InkWell(
          borderRadius: BorderRadius.circular(999.0),
          onTap: () => setState(() => _breakdownFilter = f),
          child: Container(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 12.0,
              vertical: 5.5,
            ),
            decoration: BoxDecoration(
              color: selected
                  ? colors.primary
                  : (isDark ? colors.surfaceMuted : const Color(0xFFE5EEF4)),
              borderRadius: BorderRadius.circular(999.0),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : colors.textSecondary,
              ),
            ),
          ),
        ),
      );
    }

    return AppScaffold(
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(16.0, 14.0, 16.0, 24.0),
        children: [
          Row(
            children: [
              InkWell(
                customBorder: const CircleBorder(),
                onTap: () {
                  if (_reviewIsRoot) {
                    Navigator.of(context).pop();
                  } else {
                    setState(() => _showReview = false);
                  }
                },
                child: Container(
                  width: 34.0,
                  height: 34.0,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: colors.surface,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    context.arrowBack,
                    size: 18.0,
                    color: colors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 12.0),
              Expanded(
                child: Text(
                  context.l10n.quizReviewAnswers,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: RxTypography.display(18.0, color: colors.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14.0),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                tab(
                  context.l10n.quizTabIncorrect(incorrectCount),
                  QuizBreakdownFilter.incorrectOnly,
                ),
                tab(
                  context.l10n.quizTabCorrect(correctCount),
                  QuizBreakdownFilter.correctOnly,
                ),
                tab(
                  context.l10n.quizTabAll(totalCount),
                  QuizBreakdownFilter.all,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14.0),
          if (displayed.isEmpty)
            Container(
              padding: const EdgeInsetsDirectional.all(16.0),
              decoration: BoxDecoration(
                color: isDark ? colors.successSoft : const Color(0xFFE8F6F1),
                borderRadius: BorderRadius.circular(14.0),
              ),
              child: Row(
                children: [
                  Icon(LucideIcons.checkCircle2, color: greenOk, size: 18.0),
                  const SizedBox(width: 10.0),
                  Expanded(
                    child: Text(
                      _breakdownFilter == QuizBreakdownFilter.incorrectOnly
                          ? l10n.flawlessAnswersMsg
                          : '',
                      style: TextStyle(
                        fontSize: 13.0,
                        fontWeight: FontWeight.w600,
                        color: greenOk,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            for (final item in displayed)
              Padding(
                padding: const EdgeInsetsDirectional.only(bottom: 11.0),
                child: _buildReviewCard(context, item, l10n),
              ),
          const SizedBox(height: 4.0),
          Text(
            context.l10n.quizReviewFooter(
              serverResult.scorePercentage.round(),
              passMark,
            ),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.0,
              fontWeight: FontWeight.w500,
              color: colors.textTertiary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewCard(
    BuildContext context,
    _QuestionEvaluationData data,
    AppLocalizations l10n,
  ) {
    final colors = context.rxColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final greenOk = isDark ? colors.success : const Color(0xFF22A47C);
    final greenOkSoft = isDark ? colors.successSoft : const Color(0xFFE8F6F1);
    final redBad = isDark ? colors.error : const Color(0xFFE42F41);
    final redBadSoft = isDark ? colors.errorSoft : const Color(0xFFFDEEEF);
    final isCorrect = data.isCorrect;
    final selectedText = data.selectedAnswerText ?? l10n.notAnsweredLabel;
    final correctAnswer = data.correctAnswerText;

    Widget answerBox(String label, String text, Color labelColor, Color bg) {
      return Container(
        width: double.infinity,
        margin: const EdgeInsetsDirectional.only(top: 7.0),
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 10.0,
          vertical: 7.0,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(8.0),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: labelColor,
              ),
            ),
            const SizedBox(height: 1.0),
            Text(
              text,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: colors.textSecondary,
                height: 1.3,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsetsDirectional.all(12.0),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(14.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 14.0,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _resultStatusSquare(context, isCorrect, size: 22.0),
              const SizedBox(width: 9.0),
              Expanded(
                child: Text(
                  '${data.index + 1}. ${data.question.question}',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: colors.textPrimary,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 31.0),
            child: Column(
              children: [
                if (!isCorrect)
                  answerBox(
                    context.l10n.quizYourAnswer,
                    selectedText,
                    redBad,
                    redBadSoft,
                  ),
                if (correctAnswer != null && correctAnswer.isNotEmpty)
                  answerBox(
                    context.l10n.quizCorrectAnswer,
                    correctAnswer,
                    greenOk,
                    greenOkSoft,
                  )
                else if (isCorrect)
                  answerBox(
                    context.l10n.quizYourAnswer,
                    selectedText,
                    greenOk,
                    greenOkSoft,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Hexagon badge used on the quiz result hero (stands in for the v2 3D badge).
class _ResultBadge extends StatelessWidget {
  final bool passed;
  const _ResultBadge({required this.passed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 64.0,
      height: 72.0,
      child: CustomPaint(
        painter: _HexPainter(passed: passed),
        child: Center(
          child: Icon(
            passed ? LucideIcons.droplet : LucideIcons.rotateCcw,
            size: 26.0,
            color: Colors.white.withValues(alpha: 0.92),
          ),
        ),
      ),
    );
  }
}

class _HexPainter extends CustomPainter {
  final bool passed;
  _HexPainter({required this.passed});

  Path _hex(Size s, double inset) {
    final w = s.width;
    final h = s.height;
    return Path()
      ..moveTo(w / 2, inset)
      ..lineTo(w - inset, h * 0.25 + inset * 0.3)
      ..lineTo(w - inset, h * 0.75 - inset * 0.3)
      ..lineTo(w / 2, h - inset)
      ..lineTo(inset, h * 0.75 - inset * 0.3)
      ..lineTo(inset, h * 0.25 + inset * 0.3)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawShadow(
      _hex(size, 0),
      const Color(0xFF00467F).withValues(alpha: 0.35),
      6.0,
      false,
    );
    canvas.drawPath(_hex(size, 0), Paint()..color = const Color(0xFFE9EEF3));
    canvas.drawPath(
      _hex(size, 6),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF6CC0F0), Color(0xFF3A9BE0)],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(covariant _HexPainter old) => old.passed != passed;
}
