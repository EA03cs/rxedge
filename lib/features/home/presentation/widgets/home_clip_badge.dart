import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

/// The "this product has a short clip" marker: a small play disc drawn over the
/// pack shot, so the card says there is a 5-10 second video before it is tapped.
class ClipPlayBadge extends StatelessWidget {
  final double size;
  final String? tooltip;

  const ClipPlayBadge({super.key, this.size = 26, this.tooltip});

  @override
  Widget build(BuildContext context) {
    final badge = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.62),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: 0.85), width: 1.2),
      ),
      child: Icon(
        LucideIcons.play,
        size: size * 0.5,
        color: Colors.white,
      ),
    );
    if (tooltip == null) return badge;
    return Tooltip(message: tooltip!, child: badge);
  }
}
