import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../app/l10n/l10n.dart';
import '../../../../app/theme/theme.dart';
import '../../../../core/services/sync_service.dart';
import '../../../../core/storage/offline_queue_service.dart';
import '../../../../core/widgets/v2_sky_background.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/feedback_entities.dart';
import '../controllers/feedback_controller.dart';
import '../widgets/feedback_skeleton_loader.dart';
import '../widgets/rep_voice_widgets.dart';
import 'feedback_detail_screen.dart';
import 'feedback_form_screen.dart';

/// Rep Voice list screen (Figma v2 frame 09).
///
/// Two option cards (Drs. Objection, Competitors Activities), the rep's own
/// submissions from `/feedback/my-submissions`, a "How it works" card and the
/// privacy note. All colours come from `context.rxColors`.
class FeedbackScreen extends ConsumerWidget {
  const FeedbackScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.rxColors;
    final l10n = context.l10n;
    final submissionsAsync = ref.watch(feedbackListControllerProvider);
    final failedQueueItems = ref.watch(failedQueueItemsProvider);

    return Scaffold(
      backgroundColor: colors.background,
      body: Stack(
        children: [
          const Positioned.fill(child: V2SkyBackground()),
          SafeArea(
            bottom: false,
            child: submissionsAsync.when(
              loading: () => const FeedbackSkeletonLoader(),
              error: (err, _) => ErrorState(
                title: l10n.unableLoadFeedback,
                description: err.toString().replaceAll('Exception: ', ''),
                retryText: l10n.retry,
                onRetry: () =>
                    ref.read(feedbackListControllerProvider.notifier).refresh(),
              ),
              data: (submissions) {
                final hasPending =
                    submissions.any((s) => s.status == FeedbackStatus.pending);
                return RefreshIndicator(
                  onRefresh: () =>
                      ref.read(feedbackListControllerProvider.notifier).refresh(),
                  color: colors.primary,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsetsDirectional.fromSTEB(
                        18.0, 14.0, 18.0, 110.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.feedbackTitle,
                            style: RxTypography.display(26.0)
                                .copyWith(color: colors.textPrimary)),
                        const SizedBox(height: 3.0),
                        Text(
                          l10n.repVoiceSubtitle,
                          style: TextStyle(
                            fontSize: 12.0,
                            color: colors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 14.0),
                        if (failedQueueItems.isNotEmpty) ...[
                          _buildFailedQueueSection(
                            context: context,
                            ref: ref,
                            failedItems: failedQueueItems,
                          ),
                          const SizedBox(height: 12.0),
                        ],
                        if (hasPending) ...[
                          _PendingBanner(
                            onSync: () async {
                              await HapticFeedback.lightImpact();
                              await ref
                                  .read(syncServiceProvider)
                                  .flushQueue(force: true);
                              await ref
                                  .read(feedbackListControllerProvider.notifier)
                                  .refresh();
                            },
                          ),
                          const SizedBox(height: 12.0),
                        ],
                        _OptionCard(
                          icon: LucideIcons.messageCircle,
                          iconColor: colors.brandRed,
                          iconBackground: colors.brandRedSoft,
                          title: l10n.repVoiceObjectionTitle,
                          subtitle: l10n.repVoiceObjectionDesc,
                          onTap: () => _openForm(context, FeedbackType.doctorObjection),
                        ),
                        const SizedBox(height: 10.0),
                        _OptionCard(
                          icon: LucideIcons.bell,
                          iconColor: colors.primary,
                          iconBackground: colors.primarySoft,
                          title: l10n.repVoiceCompetitorTitle,
                          subtitle: l10n.repVoiceCompetitorDesc,
                          onTap: () => _openForm(context, FeedbackType.competitorClaim),
                        ),
                        const SizedBox(height: 10.0),
                        RepVoiceCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              RepVoiceCaption(l10n.repVoiceMySubmissions),
                              const SizedBox(height: 8.0),
                              if (submissions.isEmpty)
                                Padding(
                                  padding: const EdgeInsetsDirectional.symmetric(
                                      vertical: 10.0),
                                  child: Text(
                                    l10n.emptySubmissionsDesc,
                                    style: TextStyle(
                                        fontSize: 12.0,
                                        color: colors.textSecondary),
                                  ),
                                )
                              else
                                for (final item in submissions)
                                  _SubmissionRow(
                                    item: item,
                                    onTap: () => Navigator.of(context,
                                            rootNavigator: true)
                                        .push<void>(MaterialPageRoute<void>(
                                      builder: (_) => FeedbackDetailScreen(
                                          submissionId: item.id),
                                    )),
                                  ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10.0),
                        RepVoiceCard(
                          tinted: true,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              RepVoiceCaption(l10n.repVoiceHowItWorks),
                              const SizedBox(height: 6.0),
                              for (final s in [
                                l10n.repVoiceStep1,
                                l10n.repVoiceStep2,
                                l10n.repVoiceStep3,
                                l10n.repVoiceStep4,
                              ])
                                Padding(
                                  padding: const EdgeInsetsDirectional.only(
                                      bottom: 3.0),
                                  child: Text(s,
                                      style: TextStyle(
                                          fontSize: 10.5,
                                          height: 1.3,
                                          color: colors.textSecondary)),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10.0),
                        Row(
                          children: [
                            Icon(LucideIcons.lock,
                                size: 11.0, color: colors.textTertiary),
                            const SizedBox(width: 5.0),
                            Expanded(
                              child: Text(
                                l10n.repVoiceListPrivacy,
                                style: TextStyle(
                                    fontSize: 10.0,
                                    color: colors.textTertiary),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _openForm(BuildContext context, FeedbackType type) {
    Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute<void>(builder: (_) => FeedbackFormScreen(type: type)),
    );
  }

  Widget _buildFailedQueueSection({
    required BuildContext context,
    required WidgetRef ref,
    required List<OfflineQueueItem> failedItems,
  }) {
    final colors = context.rxColors;
    final textTheme = Theme.of(context).textTheme;
    final l10n = context.l10n;

    return Container(
      padding: const EdgeInsetsDirectional.all(12.0),
      decoration: BoxDecoration(
        color: colors.errorSoft,
        borderRadius: BorderRadius.circular(14.0),
        border: Border.all(
          color: colors.error.withValues(alpha: 0.3),
          width: 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.alertTriangle, size: 18.0, color: colors.error),
              const SizedBox(width: 8.0),
              Expanded(
                child: Text(
                  l10n.failedSyncWarning,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8.0),
          ...failedItems.map((item) {
            final itemTitle = item.payload['title']?.toString().trim();
            final label = (itemTitle != null && itemTitle.isNotEmpty)
                ? itemTitle
                : item.endpoint;
            final statusPrefix = item.lastErrorStatusCode != null
                ? 'HTTP ${item.lastErrorStatusCode}: '
                : '';
            final errorDetail =
                '$statusPrefix${item.lastErrorMessage ?? l10n.submissionFailedFallback}';

            return Container(
              margin: const EdgeInsetsDirectional.only(top: 6.0),
              padding: const EdgeInsetsDirectional.all(10.0),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10.0),
                border: Border.all(
                  color: colors.error.withValues(alpha: 0.2),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2.0),
                  Text(
                    errorDetail,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.error,
                      fontSize: 11.5,
                    ),
                  ),
                  const SizedBox(height: 6.0),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () async {
                          await HapticFeedback.lightImpact();
                          await ref.read(syncServiceProvider).discardItem(item.id);
                        },
                        child: Text(
                          l10n.actionDiscard,
                          style: textTheme.labelSmall?.copyWith(
                            color: colors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4.0),
                      TextButton(
                        onPressed: () async {
                          final messenger = ScaffoldMessenger.of(context);
                          final retryFailedMsg = l10n.syncRetryFailed;
                          await HapticFeedback.lightImpact();
                          final ok = await ref
                              .read(syncServiceProvider)
                              .retryItem(item.id);
                          if (ok) {
                            await ref
                                .read(feedbackListControllerProvider.notifier)
                                .refresh();
                          } else {
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(retryFailedMsg),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        },
                        child: Text(
                          l10n.retry,
                          style: textTheme.labelSmall?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _OptionCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _OptionCard({
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.rxColors;
    return RepVoiceCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 34.0,
            height: 34.0,
            decoration: BoxDecoration(
              color: iconBackground,
              borderRadius: BorderRadius.circular(10.0),
            ),
            child: Icon(icon, size: 17.0, color: iconColor),
          ),
          const SizedBox(width: 11.0),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontSize: 13.0,
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary)),
                const SizedBox(height: 1.0),
                Text(subtitle,
                    style: TextStyle(
                        fontSize: 10.5, color: colors.textSecondary)),
              ],
            ),
          ),
          Icon(
            Directionality.of(context) == TextDirection.rtl
                ? LucideIcons.chevronLeft
                : LucideIcons.chevronRight,
            size: 16.0,
            color: colors.textTertiary,
          ),
        ],
      ),
    );
  }
}

class _SubmissionRow extends StatelessWidget {
  final FeedbackItemEntity item;
  final VoidCallback onTap;

  const _SubmissionRow({required this.item, required this.onTap});

  String _when(BuildContext context) {
    final l10n = context.l10n;
    final now = DateTime.now();
    final days = DateTime(now.year, now.month, now.day)
        .difference(DateTime(item.submittedAt.year, item.submittedAt.month,
            item.submittedAt.day))
        .inDays;
    if (days <= 0) return l10n.repVoiceToday;
    if (days == 1) return l10n.repVoiceYesterday;
    if (days < 7) return l10n.repVoiceDaysAgo(days);
    return DateFormat.yMMMd(Localizations.localeOf(context).toString())
        .format(item.submittedAt);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.rxColors;
    final l10n = context.l10n;
    final isAnswered = item.status == FeedbackStatus.answered;
    final tile = switch (item.status) {
      FeedbackStatus.answered => colors.success,
      FeedbackStatus.seen => colors.textSecondary,
      _ => colors.brandRed,
    };
    final kind = item.type == FeedbackType.competitorClaim
        ? l10n.repVoiceCompetitorTitle
        : l10n.repVoiceObjectionTitle;
    final pillLabel = switch (item.status) {
      FeedbackStatus.answered => l10n.repVoiceAnswered,
      FeedbackStatus.seen => l10n.repVoiceSeen,
      FeedbackStatus.pending => l10n.statusPending,
      _ => l10n.statusSent,
    };

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10.0),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(vertical: 6.0),
        child: Row(
          children: [
            Container(
              width: 28.0,
              height: 28.0,
              decoration: BoxDecoration(
                color: tile,
                borderRadius: BorderRadius.circular(8.0),
              ),
              child: const Icon(LucideIcons.messageSquare,
                  size: 14.0, color: Colors.white),
            ),
            const SizedBox(width: 9.0),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('\u201C${item.title}\u201D',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: colors.textPrimary)),
                  Text('$kind \u00B7 ${_when(context)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 9.5, color: colors.textSecondary)),
                ],
              ),
            ),
            const SizedBox(width: 8.0),
            Container(
              padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 9.0, vertical: 3.0),
              decoration: BoxDecoration(
                color: isAnswered ? colors.successSoft : colors.surfaceMuted,
                borderRadius: BorderRadius.circular(20.0),
              ),
              child: Text(pillLabel,
                  style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: isAnswered
                          ? colors.success
                          : colors.textSecondary)),
            ),
          ],
        ),
      ),
    );
  }
}

class _PendingBanner extends StatelessWidget {
  final Future<void> Function() onSync;
  const _PendingBanner({required this.onSync});

  @override
  Widget build(BuildContext context) {
    final colors = context.rxColors;
    final l10n = context.l10n;
    return Container(
      padding: const EdgeInsetsDirectional.all(12.0),
      decoration: BoxDecoration(
        color: colors.warningSoft,
        borderRadius: BorderRadius.circular(14.0),
        border: Border.all(color: colors.warning.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.cloudOff, size: 18.0, color: colors.warning),
          const SizedBox(width: 10.0),
          Expanded(
            child: Text(
              l10n.pendingOfflineWarning,
              style: TextStyle(
                  fontSize: 12.0,
                  color: colors.warning,
                  fontWeight: FontWeight.w600),
            ),
          ),
          TextButton(onPressed: onSync, child: Text(l10n.actionSyncNow)),
        ],
      ),
    );
  }
}
