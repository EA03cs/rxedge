import 'package:flutter/material.dart';
import '../../app/l10n/l10n.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../theme/theme.dart';

/// RxEdge Offline Banner
///
/// Follows UX Law:
/// "Every screen has designed offline states. Calm, confident, non-blocking."
class OfflineBanner extends StatelessWidget {
  final String? message;
  final VoidCallback? onRetry;
  final bool isVisible;

  const OfflineBanner({
    super.key,
    this.message,
    this.onRetry,
    this.isVisible = true,
  });

  @override
  Widget build(BuildContext context) {
    if (!isVisible) return const SizedBox.shrink();

    final colors = context.rxColors;
    final textTheme = Theme.of(context).textTheme;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      width: double.infinity,
      margin: const EdgeInsetsDirectional.symmetric(
        horizontal: RxSpacing.s16,
        vertical: RxSpacing.s8,
      ),
      decoration: BoxDecoration(
        color: colors.primarySoft,
        borderRadius: BorderRadius.circular(12.0),
      ),
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 12.0,
        vertical: 8.0,
      ),
      child: SafeArea(
        top: false,
        bottom: false,
        child: Row(
          children: [
            Icon(LucideIcons.wifi, size: 14.0, color: colors.primary),
            const SizedBox(width: RxSpacing.s8),
            Expanded(
              child: Text(
                message ?? "You're offline. Saved content still works.",
                style: textTheme.bodySmall?.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 10.5,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(width: RxSpacing.s8),
              InkWell(
                onTap: onRetry,
                borderRadius: RxRadii.borderButton,
                child: Padding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: RxSpacing.s6,
                    vertical: RxSpacing.s2,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        LucideIcons.rotateCw,
                        size: 13.0,
                        color: colors.primary,
                      ),
                      const SizedBox(width: RxSpacing.s4),
                      Text(
                        context.l10n.retry,
                        style: textTheme.labelSmall?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
