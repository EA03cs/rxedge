import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../app/l10n/l10n.dart';
import '../../../../app/router/app_router.dart';
import '../../../../app/theme/theme.dart';
import '../../../search/presentation/screens/search_screen.dart';

/// Global Search Bar trigger on the Home Tab
///
/// Features:
/// - 48dp touch target
/// - Flat surface with hairline 1px border
/// - 12dp radius (RxRadii.borderInput)
/// - Directional search icon and placeholder
class HomeSearchBar extends StatelessWidget {
  const HomeSearchBar({super.key});

  void _openSearch(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(AppRoutes.search);
      return;
    }
    Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(builder: (_) => const SearchScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final l10n = context.l10n;

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: RxSpacing.s16),
      child: Semantics(
        button: true,
        label: l10n.searchHintHome,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30.0),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF00386E).withValues(alpha: 0.18),
                blurRadius: 24.0,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Material(
            color: context.rxColors.surface,
            borderRadius: BorderRadius.circular(30.0),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              borderRadius: BorderRadius.circular(30.0),
              onTap: () => _openSearch(context),
              child: SizedBox(
                height: 52.0,
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16.0, 4.0, 8.0, 4.0),
                  child: Row(
                    children: [
                      Icon(
                        LucideIcons.search,
                        size: 18.0,
                        color: context.rxColors.textPrimary,
                      ),
                      const SizedBox(width: RxSpacing.s12),
                      Expanded(
                        child: Text(
                          l10n.searchHintHome,
                          style: textTheme.bodyMedium?.copyWith(
                            color: context.rxColors.textTertiary,
                            fontSize: 13.5,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Container(
                        width: 36.0,
                        height: 36.0,
                        decoration: BoxDecoration(
                          color: context.rxColors.primary,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          LucideIcons.arrowRight,
                          size: 16.0,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
