import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../app/router/app_router.dart';
import '../../../../app/theme/theme.dart';
import '../../../../core/widgets/mentholatum_logo.dart';
import '../../../../core/widgets/product_visual.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../notifications/presentation/controllers/notifications_controller.dart';

/// Top Header of the Home Screen matching the executive clinical design:
/// - Corporate Mentholatum Brand Bar (Logo, Language dropdown pill, Notification Bell with red dot, Teal Avatar)
/// - Greeting Row: "Good afternoon, / Ahmed / Keep learning. Keep growing." with 3D Graduation Cap & Books illustration.
class HomeHeader extends ConsumerWidget {
  /// Product shown in the hero. Any product works: uses its image when it has one, else a generic fallback.
  final String? productName;
  final String? productImageUrl;
  const HomeHeader({super.key, this.productName, this.productImageUrl});

  String _getSalutation(BuildContext context) {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return 'Good morning,';
    } else if (hour < 17) {
      return 'Good afternoon,';
    } else {
      return 'Good evening,';
    }
  }

  String _getInitials(String displayName) {
    final parts = displayName.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    } else if (parts.isNotEmpty && parts[0].isNotEmpty) {
      return parts[0][0].toUpperCase();
    }
    return 'RX';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.rxColors;
    final textTheme = Theme.of(context).textTheme;
    final authState = ref.watch(authControllerProvider);
    final user = authState is AuthAuthenticated ? authState.user : null;

    final displayName = (user?.displayName.trim().isNotEmpty ?? false)
        ? user!.displayName
        : 'Representative';
    final firstName = displayName.split(' ').first;
    final salutation = _getSalutation(context);

    return Container(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0.8, -0.9),
          radius: 1.5,
          colors: [Color(0xFF2F8FD6), Color(0xFF0A6FBC), Color(0xFF005CA8), Color(0xFF00467F)],
          stops: [0.0, 0.38, 0.62, 1.0],
        ),
        borderRadius: BorderRadiusDirectional.only(
          bottomStart: Radius.circular(RxRadii.hero),
          bottomEnd: Radius.circular(RxRadii.hero),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Soft glow behind the product.
          PositionedDirectional(
            end: -40,
            top: 20,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  Colors.white.withValues(alpha: 0.28),
                  Colors.white.withValues(alpha: 0.0),
                ]),
              ),
            ),
          ),
          PositionedDirectional(
            end: 18,
            top: 52,
            child: ProductVisual(
              name: productName ?? '',
              imageUrl: productImageUrl,
              height: 150,
              rotation: 0.22,
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                RxSpacing.s16, RxSpacing.s12, RxSpacing.s16, RxSpacing.s40,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsetsDirectional.symmetric(horizontal: 10, vertical: 5),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          borderRadius: RxRadii.borderPill,
                        ),
                        child: const MentholatumLogo(height: 20.0),
                      ),
                      const Spacer(),
                      Consumer(
                        builder: (context, ref, _) {
                          final unreadCount = ref.watch(unreadNotificationsCountProvider);
                          return InkWell(
                            onTap: () => context.push(AppRoutes.notifications),
                            borderRadius: BorderRadius.circular(20.0),
                            child: Container(
                              width: 40.0,
                              height: 40.0,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.16),
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
                              ),
                              child: Stack(
                                clipBehavior: Clip.none,
                                alignment: Alignment.center,
                                children: [
                                  const Icon(LucideIcons.bell, size: 18.0, color: Colors.white),
                                  if (unreadCount > 0)
                                    PositionedDirectional(
                                      top: 9.0,
                                      end: 9.0,
                                      child: Container(
                                        width: 8,
                                        height: 8,
                                        decoration: BoxDecoration(
                                          color: colors.brandRed,
                                          shape: BoxShape.circle,
                                          border: Border.all(color: Colors.white, width: 1.5),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: RxSpacing.s8),
                      InkWell(
                        onTap: () => context.push(AppRoutes.profile),
                        borderRadius: BorderRadius.circular(20.0),
                        child: Container(
                          width: 40.0,
                          height: 40.0,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.15),
                                blurRadius: 8.0,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            _getInitials(displayName),
                            style: textTheme.labelMedium?.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: RxSpacing.s24),
                  SizedBox(
                    width: 220,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          salutation,
                          style: textTheme.headlineSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 26,
                            letterSpacing: -0.6,
                            height: 1.12,
                          ),
                        ),
                        Text(
                          firstName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.headlineSmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.65),
                            fontWeight: FontWeight.w400,
                            fontSize: 26,
                            letterSpacing: -0.6,
                            height: 1.12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
