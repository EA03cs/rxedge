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

/// RxEdge Bottom Navigation Bar
///
/// Floating pill detached from the screen edges (Figma v2 style). Every tab
/// always shows its label under its icon; the active tab is a filled pill
/// (dark navy with light content in light mode, light pill with dark navy
/// content in dark mode).
///
/// Features:
/// - Floating pill capsule with soft ambient shadow
/// - All labels always visible, wrapping to 2 lines when needed
/// - Haptic selection feedback on tap
/// - Equal-width slots keep labels inside the bar on small screens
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

  /// Active pill in light mode: solid navy (Figma v2 Home frame sample).
  static const Color _activePillLight = Color(0xFF14263E);

  /// Inactive icon/label color in light mode (Figma v2 Home frame sample).
  static const Color _inactiveLight = Color(0xFF606368);

  /// Active pill in dark mode: the reverse of light - light pill, dark content.
  static const Color _activePillDark = Color(0xFFEAF2FA);

  /// Content color on the dark-mode active pill.
  static const Color _onActivePillDark = Color(0xFF14263E);

  @override
  Widget build(BuildContext context) {
    final colors = context.rxColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mediaQuery = MediaQuery.of(context);
    final clampedScaler = mediaQuery.textScaler.clamp(maxScaleFactor: 1.15);

    final inactiveColor = isDark ? colors.textSecondary : _inactiveLight;
    final activePillColor = isDark ? _activePillDark : _activePillLight;
    final activeContentColor = isDark ? _onActivePillDark : Colors.white;

    return SafeArea(
      top: false,
      child: Container(
        color: Colors.transparent,
        padding: const EdgeInsetsDirectional.fromSTEB(12, 4, 12, 8),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: isDark ? colors.surface : Colors.white,
            borderRadius: RxRadii.borderPill,
            border: Border.all(
              color: isDark ? colors.border : Colors.white,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF00386E).withValues(alpha: 0.22),
                blurRadius: 30.0,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: MediaQuery(
            data: mediaQuery.copyWith(textScaler: clampedScaler),
            child: Container(
              height: 64.0,
              padding: const EdgeInsets.symmetric(horizontal: 3.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: List.generate(items.length, (index) {
                  final item = items[index];
                  final isSelected = currentIndex == index;
                  final displayIcon = isSelected
                      ? (item.activeIcon ?? item.icon)
                      : item.icon;
                  final contentColor = isSelected
                      ? activeContentColor
                      : inactiveColor;

                  return Expanded(
                    // The selected pill grows wider so long labels sit
                    // comfortably; the other tabs shrink a bit to compensate.
                    flex: isSelected ? 13 : 10,
                    child: Semantics(
                      button: true,
                      selected: isSelected,
                      label: item.label,
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            onTap(index);
                          },
                          splashColor: (isSelected
                                  ? activeContentColor
                                  : colors.primary)
                              .withValues(alpha: 0.12),
                          highlightColor: Colors.transparent,
                          borderRadius: RxRadii.borderPill,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            margin: const EdgeInsets.symmetric(
                              vertical: 3.0,
                              horizontal: 1.5,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 2.0,
                              vertical: 3.0,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected ? activePillColor : null,
                              borderRadius: RxRadii.borderPill,
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                        color: activePillColor.withValues(
                                          alpha: 0.30,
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
                                _NavIcon(
                                  item: item,
                                  icon: displayIcon,
                                  color: contentColor,
                                  size: 20.0,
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
                                    color: contentColor,
                                    letterSpacing: -0.15,
                                    height: 1.12,
                                  ),
                                ),
                              ],
                            ),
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

class _NavIcon extends StatelessWidget {
  final NavItemData item;
  final IconData icon;
  final Color color;
  final double size;

  const _NavIcon({
    required this.item,
    required this.icon,
    required this.color,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.rxColors;
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        Icon(icon, size: size, color: color),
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
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: Colors.white, width: 1.5),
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
    );
  }
}
