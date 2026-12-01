import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../app/theme/theme.dart';

/// Clean "Coming Soon" & "To be developed later" Card for Material Sections
///
/// Implements client requirement:
/// "3. For a type with no material, show a clear "Coming soon" state
/// (e.g. Visual Aids: "to be developed later"; Rohto Aqua has no material yet).
/// Never show a blank screen."
class MaterialSectionComingSoonCard extends StatelessWidget {
  final String title;
  final String message;
  final String badgeText;
  final IconData icon;
  final VoidCallback? onTap;

  const MaterialSectionComingSoonCard({
    super.key,
    required this.title,
    required this.message,
    required this.badgeText,
    this.icon = LucideIcons.clock,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.rxColors;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(
          color: colors.border,
          width: 1.0,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12.0),
        child: InkWell(
          onTap: onTap ??
              () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(message),
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8.0),
                    ),
                    duration: const Duration(seconds: 2),
                  ),
                );
              },
          borderRadius: BorderRadius.circular(12.0),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 14.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Icon Container
                Container(
                  width: 38.0,
                  height: 38.0,
                  decoration: BoxDecoration(
                    color: colors.surfaceMuted, // Slate 100
                    borderRadius: BorderRadius.circular(10.0),
                    border: Border.all(
                      color: colors.border,
                      width: 1.0,
                    ),
                  ),
                  child: Icon(
                    icon,
                    size: 18.0,
                    color: colors.textSecondary, // Slate 500
                  ),
                ),
                const SizedBox(width: 12.0),

                // Title + Description
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: TextStyle(
                                fontSize: 14.0,
                                fontWeight: FontWeight.w700,
                                color: colors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8.0),
                          // Status Badge
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8.0,
                              vertical: 3.0,
                            ),
                            decoration: BoxDecoration(
                              color: colors.primarySoft, 
                              borderRadius: BorderRadius.circular(6.0),
                              border: Border.all(
                                color: colors.border,
                                width: 1.0,
                              ),
                            ),
                            child: Text(
                              badgeText,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: colors.primary
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4.0),
                      Text(
                        message,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: colors.textSecondary,
                          height: 1.35,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
