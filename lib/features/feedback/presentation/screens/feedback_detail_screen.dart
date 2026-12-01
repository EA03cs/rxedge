import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../app/l10n/l10n.dart';
import '../../../../app/theme/theme.dart';
import '../../../../core/widgets/v2_sky_background.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/feedback_entities.dart';
import '../controllers/feedback_controller.dart';
import '../widgets/rep_voice_widgets.dart';
import '../widgets/voice_note_player_card.dart';

/// Screen displaying the full details of a submitted feedback item and marketing response
class FeedbackDetailScreen extends ConsumerWidget {
  final String submissionId;

  const FeedbackDetailScreen({
    super.key,
    required this.submissionId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.rxColors;
    final textTheme = Theme.of(context).textTheme;
    final l10n = context.l10n;

    final listAsync = ref.watch(feedbackListControllerProvider);
    final item = ref.watch(feedbackDetailProvider(submissionId));

    if (item == null) {
      if (listAsync.isLoading) {
        return AppScaffold(
          appBar: AppBar(title: Text(l10n.feedbackDetailsTitle)),
          body: const Center(child: CircularProgressIndicator()),
        );
      }
      if (listAsync.hasError) {
        return AppScaffold(
          appBar: AppBar(title: Text(l10n.feedbackDetailsTitle)),
          body: ErrorState(
            title: l10n.unableLoadFeedback,
            description: listAsync.error.toString().replaceAll('Exception: ', ''),
            retryText: l10n.retry,
            onRetry: () => ref.read(feedbackListControllerProvider.notifier).refresh(),
          ),
        );
      }
      return AppScaffold(
        appBar: AppBar(title: Text(l10n.feedbackDetailsTitle)),
        body: Center(child: Text(l10n.submissionNotFound)),
      );
    }

    final dateFormatted = DateFormat.yMMMd('en').add_jm().format(item.submittedAt);

    return Scaffold(
      backgroundColor: colors.background,
      body: Stack(
        children: [
          const Positioned.fill(child: V2SkyBackground()),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(18.0, 14.0, 18.0, 4.0),
                  child: Row(
                    children: [
                      Material(
                        color: colors.surface,
                        shape: const CircleBorder(),
                        elevation: 1.5,
                        shadowColor: colors.primary.withValues(alpha: 0.2),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => Navigator.of(context).maybePop(),
                          child: SizedBox(
                            width: 30.0,
                            height: 30.0,
                            child: Icon(
                              Directionality.of(context) == TextDirection.rtl
                                  ? LucideIcons.chevronRight
                                  : LucideIcons.chevronLeft,
                              size: 16.0,
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10.0),
                      Expanded(
                        child: Text(l10n.feedbackDetailsTitle,
                            style: RxTypography.display(20.0)
                                .copyWith(color: colors.textPrimary)),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsetsDirectional.fromSTEB(18.0, 10.0, 18.0, 24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status & Date Banner Card
            RepVoiceCard(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _typeName(context, item.type),
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: colors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: RxSpacing.s4),
                        Text(
                          dateFormatted,
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.textSecondary,
                            fontSize: 12.0,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: RxSpacing.s8),
                  _buildStatusBadge(context, item.status),
                ],
              ),
            ),
            const SizedBox(height: RxSpacing.s16),

            // Submission Content Details Card
            RepVoiceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.fieldSubmissionHeader,
                    style: textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: RxSpacing.s12),
                  const Divider(height: 1.0),
                  const SizedBox(height: RxSpacing.s12),

                  if (item.type == FeedbackType.doctorObjection) ...[
                    if (item.product != null && item.product!.isNotEmpty) ...[
                      _buildFieldRow(context, l10n.labelProduct, item.product!),
                      const SizedBox(height: RxSpacing.s12),
                    ],
                    _buildFieldRow(
                      context,
                      l10n.labelDoctorObjection,
                      (item.objection != null && item.objection!.isNotEmpty)
                          ? item.objection!
                          : (item.details ?? '-'),
                    ),
                    if (item.doctorSpecialty != null && item.doctorSpecialty!.isNotEmpty) ...[
                      const SizedBox(height: RxSpacing.s12),
                      _buildFieldRow(context, l10n.labelDoctorSpecialty, item.doctorSpecialty!),
                    ],
                    if (item.howResponded != null && item.howResponded!.isNotEmpty) ...[
                      const SizedBox(height: RxSpacing.s12),
                      _buildFieldRow(context, l10n.labelHowResponded, item.howResponded!),
                    ],
                  ] else if (item.type == FeedbackType.competitorClaim) ...[
                    if (item.competitorName != null && item.competitorName!.isNotEmpty) ...[
                      _buildFieldRow(context, l10n.labelCompetitor, item.competitorName!),
                      const SizedBox(height: RxSpacing.s12),
                    ],
                    _buildFieldRow(
                      context,
                      l10n.labelClaimHeard,
                      (item.claim != null && item.claim!.isNotEmpty)
                          ? item.claim!
                          : (item.details ?? '-'),
                    ),
                    if (item.whereHeard != null && item.whereHeard!.isNotEmpty) ...[
                      const SizedBox(height: RxSpacing.s12),
                      _buildFieldRow(context, l10n.labelWhereHeard, item.whereHeard!),
                    ],
                  ] else if (item.type == FeedbackType.fieldFeedback) ...[
                    if (item.topic != null && item.topic!.isNotEmpty) ...[
                      _buildFieldRow(context, l10n.labelTopic, item.topic!),
                      const SizedBox(height: RxSpacing.s12),
                    ],
                    _buildFieldRow(context, l10n.labelDetails, item.details ?? '-'),
                    if (item.voiceNoteUrl != null && item.voiceNoteUrl!.isNotEmpty) ...[
                      const SizedBox(height: RxSpacing.s12),
                      VoiceNotePlayerCard(voiceSource: item.voiceNoteUrl!),
                    ],
                  ],
                  if (item.photoUrl != null && item.photoUrl!.isNotEmpty) ...[
                    const SizedBox(height: RxSpacing.s12),
                    Row(
                      children: [
                        Icon(LucideIcons.image, size: 16.0, color: colors.primary),
                        const SizedBox(width: RxSpacing.s8),
                        Text(
                          l10n.photoAttachedLabel,
                          style: textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: colors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: RxSpacing.s8),
                    ClipRRect(
                      borderRadius: RxRadii.borderInput,
                      child: RxNetworkImage(
                        imageUrl: item.photoUrl!,
                        height: 180.0,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: RxSpacing.s16),

            // Marketing Reply Card or Status State
            if (item.status == FeedbackStatus.answered && item.marketingReply != null) ...[
              Container(
                padding: const EdgeInsetsDirectional.all(RxSpacing.s16),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.04),
                  borderRadius: RxRadii.borderCard,
                  border: Border.all(
                    color: colors.primary.withValues(alpha: 0.25),
                    width: RxShadows.hairlineBorderWidth,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(LucideIcons.messagesSquare, size: 20.0, color: colors.primary),
                        const SizedBox(width: RxSpacing.s10),
                        Expanded(
                          child: Text(
                            l10n.marketingReply,
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: colors.primary,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: Icon(LucideIcons.copy, size: 16.0, color: colors.primary),
                          tooltip: 'Copy reply',
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: item.marketingReply!));
                            HapticFeedback.lightImpact();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Reply copied to clipboard'),
                                duration: Duration(seconds: 2),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: RxSpacing.s10),
                    Text(
                      item.marketingReply!,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.textPrimary,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: RxSpacing.s12),
                    const Divider(height: 1.0),
                    const SizedBox(height: RxSpacing.s8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.repliedBy ?? l10n.medicalAffairsDefault,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: colors.textSecondary,
                              fontSize: 12.0,
                            ),
                          ),
                        ),
                        if (item.repliedAt != null) ...[
                          const SizedBox(width: RxSpacing.s8),
                          Text(
                            DateFormat.MMMd('en').add_jm().format(item.repliedAt!),
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.textTertiary,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ] else if (item.status == FeedbackStatus.pending) ...[
              Container(
                padding: const EdgeInsetsDirectional.all(RxSpacing.s16),
                decoration: BoxDecoration(
                  color: colors.warningSoft,
                  borderRadius: RxRadii.borderCard,
                  border: Border.all(
                    color: colors.warning.withValues(alpha: 0.25),
                    width: RxShadows.hairlineBorderWidth,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(LucideIcons.cloudOff, size: 20.0, color: colors.warning),
                    const SizedBox(width: RxSpacing.s12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.feedbackQueuedTitle,
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: colors.warning,
                            ),
                          ),
                          const SizedBox(height: RxSpacing.s4),
                          Text(
                            l10n.offlineQueueInfo,
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.textSecondary,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              Container(
                padding: const EdgeInsetsDirectional.all(RxSpacing.s16),
                decoration: BoxDecoration(
                  color: colors.surfaceMuted,
                  borderRadius: RxRadii.borderCard,
                  border: Border.all(
                    color: colors.border,
                    width: RxShadows.hairlineBorderWidth,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(LucideIcons.clock, size: 18.0, color: colors.textSecondary),
                    const SizedBox(width: RxSpacing.s12),
                    Expanded(
                      child: Text(
                        l10n.noReplyYet,
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.textSecondary,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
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

  Widget _buildFieldRow(BuildContext context, String label, String value) {
    final colors = context.rxColors;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: colors.textSecondary,
            fontSize: 11.5,
          ),
        ),
        const SizedBox(height: RxSpacing.s4),
        Text(
          value,
          style: textTheme.bodyMedium?.copyWith(
            color: colors.textPrimary,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBadge(BuildContext context, FeedbackStatus status) {
    final l10n = context.l10n;
    switch (status) {
      case FeedbackStatus.pending:
        return StatusBadge(
          label: l10n.statusPending,
          variant: StatusBadgeVariant.warning,
          icon: LucideIcons.clock,
        );
      case FeedbackStatus.sent:
        return StatusBadge(
          label: l10n.statusSent,
          variant: StatusBadgeVariant.neutral,
          icon: LucideIcons.send,
        );
      case FeedbackStatus.seen:
        return StatusBadge(
          label: l10n.statusSeen,
          variant: StatusBadgeVariant.info,
          icon: LucideIcons.eye,
        );
      case FeedbackStatus.answered:
        return StatusBadge(
          label: l10n.statusAnswered,
          variant: StatusBadgeVariant.success,
          icon: LucideIcons.checkCheck,
        );
    }
  }

  String _typeName(BuildContext context, FeedbackType type) {
    final l10n = context.l10n;
    switch (type) {
      case FeedbackType.doctorObjection:
        return l10n.typeDoctorObjection;
      case FeedbackType.competitorClaim:
        return l10n.typeCompetitorClaim;
      case FeedbackType.fieldFeedback:
        return l10n.typeFieldFeedback;
    }
  }
}
