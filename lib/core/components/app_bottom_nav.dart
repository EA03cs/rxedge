import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/theme.dart';

class NavItemData {
  final IconData icon;
  final IconData? activeIcon;
  final String label;
  final String? badge;

  const NavItemData({
    required this.icon,
    this.activeIcon,
    required this.label,
    this.badge,
  });
}

/// RxEdge Modern Executive Bottom Navigation Bar
///
/// Features:
/// - Modern pill capsule indicator around active icon
/// - Smooth active/inactive icon morphing
/// - Haptic selection feedback on tap
/// - Clean floating shadow with soft ambient blur
/// - Min 48dp touch targets meeting accessibility guidelines
class AppBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<NavItemData> items;

  const AppBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.rxColors;
    final mediaQuery = MediaQuery.of(context);
    final clampedScaler = mediaQuery.textScaler.clamp(maxScaleFactor: 1.15);

    // Floating pill: detached from the screen edges with a soft blue shadow.
    return Container(
      color: Colors.transparent,
      padding: const EdgeInsetsDirectional.fromSTEB(14, 6, 14, 10),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface.withValues(alpha: 0.96),
          borderRadius: RxRadii.borderPill,
          border: Border.all(color: Colors.white),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF00386E).withValues(alpha: 0.22),
              blurRadius: 30.0,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: MediaQuery(
            data: mediaQuery.copyWith(textScaler: clampedScaler),
            child: Container(
              height: 68.0,
              padding: const EdgeInsets.symmetric(horizontal: 4.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: List.generate(items.length, (index) {
                  final item = items[index];
                  final isSelected = currentIndex == index;
                  final displayIcon = isSelected
                      ? (item.activeIcon ?? item.icon)
                      : item.icon;
                  final iconColor = isSelected
                      ? Colors.white
                      : colors.textTertiary;
                  final labelColor = isSelected
                      ? Colors.white
                      : colors.textTertiary;

                  return Expanded(
                    flex: isSelected ? 13 : 10,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onTap(index);
                        },
                        splashColor: colors.primary.withValues(alpha: 0.12),
                        highlightColor: Colors.transparent,
                        borderRadius: RxRadii.borderPill,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          margin: const EdgeInsets.symmetric(
                            vertical: 4.0,
                            horizontal: 1.0,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 2.0),
                          decoration: BoxDecoration(
                            gradient: isSelected
                                ? const LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Color(0xFF2E8BDB),
                                      Color(0xFF005CA8),
                                    ],
                                  )
                                : null,
                            borderRadius: RxRadii.borderPill,
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: colors.primary.withValues(
                                        alpha: 0.35,
                                      ),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Stack(
                                clipBehavior: Clip.none,
                                alignment: Alignment.center,
                                children: [
                                  Icon(
                                    displayIcon,
                                    size: 21.0,
                                    color: iconColor,
                                  ),
                                  if (item.badge != null)
                                    PositionedDirectional(
                                      top: -4,
                                      end: -8,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 5,
                                          vertical: 1.5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: colors.accent,
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                          border: Border.all(
                                            color: Colors.white,
                                            width: 1.5,
                                          ),
                                        ),
                                        child: Text(
                                          item.badge!,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 9.0,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 2.0),
                              Text(
                                item.label,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                softWrap: true,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: labelColor,
                                  letterSpacing: -0.15,
                                  height: 1.12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
