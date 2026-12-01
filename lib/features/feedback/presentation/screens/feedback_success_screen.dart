import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../app/l10n/l10n.dart';
import '../../../../app/theme/theme.dart';
import '../../../../core/widgets/v2_sky_background.dart';
import '../../domain/entities/feedback_entities.dart';
import '../widgets/rep_voice_widgets.dart';
import 'feedback_form_screen.dart';

/// Rep Voice "Submitted, thank you" screen (Figma v2 frame 11).
class FeedbackSuccessScreen extends StatelessWidget {
  final FeedbackItemEntity submittedItem;
  final FeedbackType type;

  const FeedbackSuccessScreen({
    super.key,
    required this.submittedItem,
    required this.type,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.rxColors;
    final l10n = context.l10n;
    final isOfflinePending = submittedItem.status == FeedbackStatus.pending;
    final accent = isOfflinePending ? colors.warning : colors.success;
    final accentSoft = isOfflinePending ? colors.warningSoft : colors.successSoft;

    void backToList() =>
        Navigator.of(context).popUntil((route) => route.isFirst);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) backToList();
      },
      child: Scaffold(
        backgroundColor: colors.background,
        body: Stack(
          children: [
            const Positioned.fill(child: V2SkyBackground()),
            const Positioned.fill(child: _ConfettiDots()),
            SafeArea(
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(18.0, 0.0, 18.0, 14.0),
                child: Column(
                  children: [
                    const Spacer(flex: 2),
                    Container(
                      width: 64.0,
                      height: 64.0,
                      decoration: BoxDecoration(
                        color: Color.alphaBlend(accent.withValues(alpha: 0.62), colors.surface),
                        borderRadius: BorderRadius.circular(20.0),
                        boxShadow: [
                          BoxShadow(
                            color: accent.withValues(alpha: 0.3),
                            blurRadius: 16.0,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Icon(
                        isOfflinePending ? LucideIcons.cloudOff : LucideIcons.check,
                        size: 34.0,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 18.0),
                    Text(
                      isOfflinePending
                          ? l10n.feedbackQueuedTitle
                          : l10n.repVoiceSubmittedTitle,
                      textAlign: TextAlign.center,
                      style: RxTypography.display(21.0)
                          .copyWith(color: colors.textPrimary),
                    ),
                    const SizedBox(height: 6.0),
                    Text(
                      isOfflinePending
                          ? l10n.feedbackQueuedExtraNote
                          : l10n.repVoiceSubmittedSubtitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11.0,
                        height: 1.35,
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 22.0),
                    RepVoiceCard(
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.repVoiceStatusLabel,
                              style: TextStyle(
                                  fontSize: 10.5, color: colors.textSecondary),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsetsDirectional.symmetric(
                                horizontal: 10.0, vertical: 3.0),
                            decoration: BoxDecoration(
                              color: isOfflinePending
                                  ? accentSoft
                                  : colors.surfaceMuted,
                              borderRadius: BorderRadius.circular(20.0),
                            ),
                            child: Text(
                              isOfflinePending
                                  ? l10n.statusPending
                                  : l10n.statusSent,
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w600,
                                color: isOfflinePending
                                    ? accent
                                    : colors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(flex: 5),
                    _FilledButton(
                      label: l10n.repVoiceBackToRepVoice,
                      onPressed: backToList,
                    ),
                    const SizedBox(height: 9.0),
                    _OutlineButton(
                      label: l10n.repVoiceSendAnother,
                      onPressed: () {
                        Navigator.of(context, rootNavigator: true)
                            .pushReplacement<void, void>(
                          MaterialPageRoute<void>(
                            builder: (_) => FeedbackFormScreen(type: type),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilledButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  const _FilledButton({required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final colors = context.rxColors;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14.0),
      child: InkWell(
        borderRadius: BorderRadius.circular(14.0),
        onTap: onPressed,
        child: Ink(
          height: 44.0,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14.0),
            gradient: LinearGradient(
              colors: [colors.primary.withValues(alpha: 0.88), colors.primaryPressed],
            ),
            boxShadow: [
              BoxShadow(
                color: colors.primary.withValues(alpha: 0.25),
                blurRadius: 10.0,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Center(
            child: Text(label,
                style: const TextStyle(
                    fontSize: 12.0,
                    fontWeight: FontWeight.w700,
                    color: Colors.white)),
          ),
        ),
      ),
    );
  }
}

class _OutlineButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  const _OutlineButton({required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final colors = context.rxColors;
    return Material(
      color: colors.surface.withValues(alpha: 0.6),
      borderRadius: BorderRadius.circular(14.0),
      child: InkWell(
        borderRadius: BorderRadius.circular(14.0),
        onTap: onPressed,
        child: Container(
          height: 44.0,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14.0),
            border: Border.all(color: colors.border),
          ),
          child: Text(label,
              style: TextStyle(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary)),
        ),
      ),
    );
  }
}

/// A few small celebratory dots behind the check, as in the v2 frame.
class _ConfettiDots extends StatelessWidget {
  const _ConfettiDots();

  @override
  Widget build(BuildContext context) {
    final colors = context.rxColors;
    Widget dot(double l, double t, double s, Color c) => Positioned(
          left: l,
          top: t,
          child: Container(
            width: s,
            height: s,
            decoration: BoxDecoration(color: c, shape: BoxShape.circle),
          ),
        );
    return IgnorePointer(
      child: LayoutBuilder(builder: (context, c) {
        final w = c.maxWidth;
        return Stack(children: [
          dot(w * 0.46, 118, 3, colors.brandRed),
          dot(w * 0.26, 205, 4, colors.primary.withValues(alpha: 0.55)),
          dot(w * 0.66, 240, 3, colors.primary.withValues(alpha: 0.4)),
          dot(w * 0.14, 283, 3, colors.brandRed.withValues(alpha: 0.7)),
          dot(w * 0.82, 214, 3, colors.brandRed.withValues(alpha: 0.5)),
          dot(w * 0.54, 330, 3, colors.primary.withValues(alpha: 0.35)),
        ]);
      }),
    );
  }
}
