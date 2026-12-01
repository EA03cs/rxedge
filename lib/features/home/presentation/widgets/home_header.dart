import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../app/router/app_router.dart';
import '../../../../app/theme/theme.dart';
import '../../../../core/widgets/mentholatum_logo.dart';
import 'home_bento.dart';
import '../../domain/entities/home_dashboard_entity.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../notifications/presentation/controllers/notifications_controller.dart';
import '../../../profile/presentation/controllers/profile_controller.dart';
import '../../../../core/widgets/rx_network_image.dart';

/// Top Header of the Home Screen matching the executive clinical design:
/// - Corporate Mentholatum Brand Bar (Logo, Language dropdown pill, Notification Bell with red dot, Teal Avatar)
/// - Greeting Row: "Good afternoon, / Ahmed / Keep learning. Keep growing." with 3D Graduation Cap & Books illustration.
class HomeHeader extends ConsumerWidget {
  /// Product shown in the hero. Any product works: uses its image when it has one, else a generic fallback.
  final String? productName;
  final String? productImageUrl;

  /// Dashboard-managed header photo (first HomeBanner). Null -> gradient + product visual.
  final String? bannerImageUrl;

  /// Rep stats shown as three chips under the greeting.
  final RepStatsEntity? stats;
  const HomeHeader({
    super.key,
    this.productName,
    this.productImageUrl,
    this.bannerImageUrl,
    this.stats,
  });

  static const _weekdays = ['Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday'];
  static const _months = ['January','February','March','April','May','June','July','August','September','October','November','December'];

  String _dateLine() {
    final d = DateTime.now();
    return '${_weekdays[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]}';
  }

  Widget _chip(String text) => Container(
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.18),
          borderRadius: RxRadii.borderPill,
          border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
        ),
        child: Text(
          text,
          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
        ),
      );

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

    final avatarUrl = ref.watch(profileControllerProvider).valueOrNull?.avatarUrl;
    final displayName = (user?.displayName.trim().isNotEmpty ?? false)
        ? user!.displayName
        : 'Representative';
    final firstName = displayName.split(' ').first;
    final salutation = _getSalutation(context);

    return Container(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0.8, -0.9),
          radius: 1.5,
          colors: [const Color(0xFF2F8FD6), const Color(0xFF0A6FBC), context.rxColors.primary, const Color(0xFF00467F)],
          stops: const [0.0, 0.38, 0.62, 1.0],
        ),
        borderRadius: const BorderRadiusDirectional.only(
          bottomStart: Radius.circular(RxRadii.hero),
          bottomEnd: Radius.circular(RxRadii.hero),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: HomePhoto(url: bannerImageUrl, asset: 'assets/images/1-home_header.jpg'),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    context.rxColors.primary.withValues(alpha: 0.72),
                    const Color(0xFF00467F).withValues(alpha: 0.88),
                  ],
                ),
              ),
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
                      const MentholatumLogo(height: 26.0, light: true),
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
                          child: (avatarUrl != null && avatarUrl.isNotEmpty)
                              ? ClipOval(
                                  child: RxNetworkImage(
                                    imageUrl: avatarUrl,
                                    width: 40.0,
                                    height: 40.0,
                                    fit: BoxFit.cover,
                                  ),
                                )
                              : Text(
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
                  const SizedBox(height: RxSpacing.s20),
                  Text(
                    _dateLine(),
                    style: textTheme.bodySmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: RxSpacing.s8),
                  Text(
                    salutation,
                    style: RxTypography.display(30, color: Colors.white),
                  ),
                  Text(
                    firstName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: RxTypography.display(
                      30,
                      color: Colors.white.withValues(alpha: 0.75),
                      weight: FontWeight.w400,
                    ),
                  ),
                  if (stats != null) ...[
                    const SizedBox(height: RxSpacing.s14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _chip('${stats!.completedLessons} lessons'),
                        _chip('${stats!.quizzesCompleted} quiz'),
                        _chip('${stats!.streakDays}-day streak'),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
