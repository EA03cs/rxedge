import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../theme/theme.dart';

/// Error state, Clear Sight v2 frame 13: white card, red alert tile, plain
/// title and message, full-width gradient "Try again" pill. Never shows raw
/// errors or status codes.
class ErrorState extends StatelessWidget {
  final String title;
  final String description;
  final String retryText;
  final VoidCallback? onRetry;
  final IconData icon;
  final EdgeInsetsDirectional padding;

  const ErrorState({
    super.key,
    required this.title,
    required this.description,
    this.retryText = 'Try again',
    this.onRetry,
    this.icon = LucideIcons.alertTriangle,
    this.padding = const EdgeInsetsDirectional.all(RxSpacing.s16),
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.rxColors;
    return Center(
      child: Padding(
        padding: padding,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsetsDirectional.fromSTEB(14.0, 16.0, 14.0, 14.0),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(18.0),
            boxShadow: [
              BoxShadow(
                color: colors.textPrimary.withValues(alpha: 0.07),
                blurRadius: 14.0,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 24.0,
                height: 24.0,
                decoration: BoxDecoration(
                  color: colors.error,
                  borderRadius: BorderRadius.circular(8.0),
                ),
                child: Icon(icon, size: 14.0, color: Colors.white),
              ),
              const SizedBox(height: 8.0),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 2.0),
              Text(
                description,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10.5,
                  height: 1.3,
                  color: colors.textSecondary,
                ),
              ),
              if (onRetry != null) ...[
                const SizedBox(height: 12.0),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(999.0),
                    onTap: onRetry,
                    child: Ink(
                      height: 32.0,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999.0),
                        gradient: LinearGradient(
                          colors: [
                            Color.lerp(colors.primary, Colors.white, 0.2)!,
                            colors.primaryPressed,
                          ],
                        ),
                      ),
                      child: Center(
                        child: Text(
                          retryText,
                          style: const TextStyle(
                            fontSize: 11.0,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
