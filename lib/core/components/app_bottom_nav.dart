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
/// Matches the Figma v2 Home nav bar: a floating pill detached from the
/// screen edges. The active tab is a solid dark-navy pill with the icon and
/// label side by side; inactive tabs show their icon only. The dark variant
/// is derived from the Figma dark Home frame (38-10): a dark surface pill
/// with a blue gradient active pill.
///
/// Features:
/// - Floating pill capsule with soft ambient shadow
/// - Active tab pill with icon + label, inactive tabs icon-only
/// - Haptic selection feedback on tap
/// - Min 44dp touch targets on inactive tabs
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

  /// Figma light active pill: solid navy sampled from the v2 Home frame.
  static const Color _activePillLight = Color(0xFF14263E);

  /// Figma light inactive icons: neutral gray sampled from the v2 Home frame.
  static const Color _inactiveLight = Color(0xFF606368);

  /// Figma dark Home frame (38-10) active pill gradient, top to bottom.
  static const List<Color> _activePillDarkGradient = [
    Color(0xFF187ACC),
    Color(0xFF0053A0),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.rxColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mediaQuery = MediaQuery.of(context);
    final clampedScaler = mediaQuery.textScaler.clamp(maxScaleFactor: 1.15);

    final inactiveColor = isDark ? colors.textSecondary : _inactiveLight;

    return Container(
      color: Colors.transparent,
      padding: const EdgeInsetsDirectional.fromSTEB(14, 6, 14, 10),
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
        child: SafeArea(
          top: false,
          child: MediaQuery(
            data: mediaQuery.copyWith(textScaler: clampedScaler),
            child: Container(
              height: 56.0,
              padding: const EdgeInsets.symmetric(horizontal: 6.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: List.generate(items.length, (index) {
                  final item = items[index];
                  final isSelected = currentIndex == index;
                  final displayIcon = isSelected
                      ? (item.activeIcon ?? item.icon)
                      : item.icon;

                  void handleTap() {
                    HapticFeedback.selectionClick();
                    onTap(index);
                  }

                  if (isSelected) {
                    return Expanded(
                      child: Semantics(
                        button: true,
                        selected: true,
                        label: item.label,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 2.0,
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: handleTap,
                              splashColor: Colors.white.withValues(
                                alpha: 0.12,
                              ),
                              highlightColor: Colors.transparent,
                              borderRadius: RxRadii.borderPill,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeOutCubic,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14.0,
                                  vertical: 10.0,
                                ),
                                decoration: BoxDecoration(
                                  color: isDark ? null : _activePillLight,
                                  gradient: isDark
                                      ? const LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: _activePillDarkGradient,
                                        )
                                      : null,
                                  borderRadius: RxRadii.borderPill,
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          (isDark
                                                  ? colors.primary
                                                  : _activePillLight)
                                              .withValues(alpha: 0.30),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    _NavIcon(
                                      item: item,
                                      icon: displayIcon,
                                      color: Colors.white,
                                      size: 20.0,
                                    ),
                                    const SizedBox(width: 6.0),
                                    Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          item.label,
                                          maxLines: 1,
                                          softWrap: false,
                                          style: const TextStyle(
                                            fontSize: 13.0,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.white,
                                            letterSpacing: -0.1,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }

                  return SizedBox(
                    width: 44.0,
                    height: double.infinity,
                    child: Semantics(
                      button: true,
                      selected: false,
                      label: item.label,
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: handleTap,
                          splashColor: colors.primary.withValues(alpha: 0.12),
                          highlightColor: Colors.transparent,
                          borderRadius: RxRadii.borderPill,
                          child: Center(
                            child: _NavIcon(
                              item: item,
                              icon: displayIcon,
                              color: inactiveColor,
                              size: 21.0,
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
