import 'package:flutter/material.dart';
import '../../../../app/theme/theme.dart';

/// White rounded card used across the v2 Rep Voice screens.
class RepVoiceCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final bool tinted;

  const RepVoiceCard({
    super.key,
    required this.child,
    this.onTap,
    this.tinted = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.rxColors;
    final box = Container(
      width: double.infinity,
      padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 13.0, vertical: 11.0),
      decoration: BoxDecoration(
        color: tinted
            ? colors.surfaceMuted.withValues(alpha: 0.7)
            : colors.surface,
        borderRadius: BorderRadius.circular(14.0),
        boxShadow: [
          BoxShadow(
            color: colors.primary.withValues(alpha: 0.06),
            blurRadius: 10.0,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
    if (onTap == null) return box;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14.0),
        child: box,
      ),
    );
  }
}

/// Small spaced uppercase caption, e.g. "MY SUBMISSIONS".
class RepVoiceCaption extends StatelessWidget {
  final String text;
  const RepVoiceCaption(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 8.5,
        letterSpacing: 0.9,
        fontWeight: FontWeight.w600,
        color: context.rxColors.textTertiary,
      ),
    );
  }
}
