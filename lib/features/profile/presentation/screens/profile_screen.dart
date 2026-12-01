import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../app/l10n/l10n.dart';
import '../../../../core/widgets/v2_sky_background.dart';
import '../../../../app/theme/theme.dart';
import '../../../../core/localization/app_locale_provider.dart';
import '../../../../core/settings/app_settings_model.dart';
import '../../../../core/settings/app_settings_provider.dart';
import '../../../../core/utils/extensions.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/profile_entities.dart';
import '../controllers/company_ranking_provider.dart';
import '../controllers/profile_controller.dart';

abstract final class _P {
  static const cyan = Color(0xFF2FB8D0);
  static const red = Color(0xFFE8444F);

  /// Largest profile photo accepted, so an oversized camera shot is stopped
  /// with a plain message instead of a failed upload.
  static const int maxAvatarBytes = 10 * 1024 * 1024;
}

/// Profile screen (Clear Sight v2): avatar, credits / rank / badges, company
/// ranking around the rep, and settings. Everything is driven by the server.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final profileAsync = ref.watch(profileControllerProvider);

    return AppScaffold(
      safeAreaTop: false,
      body: Stack(
        clipBehavior: Clip.none,
        children: [
          const Positioned.fill(child: V2SkyBackground()),
          SafeArea(
            bottom: false,
            child: profileAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => ErrorState(
                title: l10n.unableLoadProfile,
                description: err.toString().replaceAll('Exception: ', ''),
                retryText: l10n.retry,
                onRetry: () =>
                    ref.read(profileControllerProvider.notifier).refresh(),
              ),
              data: (profile) {
                final ranking = ref.watch(companyRankingProvider(profile.id));
                final rankData = ranking.valueOrNull;
                return RefreshIndicator(
                  color: context.rxColors.primary,
                  onRefresh: () async {
                    ref.invalidate(companyRankingProvider(profile.id));
                    await ref
                        .read(profileControllerProvider.notifier)
                        .refresh();
                  },
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20.0, 0.0, 20.0, 24.0),
                    child: Column(
                      children: [
                        _buildHeader(context, ref, profile),
                        const SizedBox(height: 12.0),
                        _buildStats(context, profile, rankData),
                        if (rankData != null) ...[
                          const SizedBox(height: 14.0),
                          _buildRanking(context, rankData),
                        ],
                        const SizedBox(height: 14.0),
                        _buildSettings(context, ref, profile),
                        const SizedBox(height: 22.0),
                        const MentholatumLogo(height: 24.0),
                        const SizedBox(height: 10.0),
                        TextButton.icon(
                          onPressed: () => _confirmLogout(context, ref),
                          icon: const Icon(LucideIcons.logOut, size: 15.0),
                          label: Text(l10n.logoutTitle),
                          style: TextButton.styleFrom(
                            foregroundColor: context.rxColors.textSecondary,
                            textStyle: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(fontSize: 12.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, WidgetRef ref, UserProfileEntity profile) {
    final colors = context.rxColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
        Container(
          width: 86.0,
          height: 86.0,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1E7FD0), Color(0xFF0A5AA8)],
            ),
            boxShadow: [
              BoxShadow(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.45)
                    : Colors.white.withValues(alpha: 0.65),
                spreadRadius: 4.0,
              ),
              BoxShadow(
                color: colors.primary.withValues(alpha: 0.22),
                blurRadius: 24.0,
                spreadRadius: 2.0,
              ),
            ],
          ),
          alignment: Alignment.center,
          child: (profile.avatarUrl != null && profile.avatarUrl!.isNotEmpty)
              ? ClipOval(
                  child: RxNetworkImage(
                    imageUrl: profile.avatarUrl,
                    width: 86.0,
                    height: 86.0,
                    fit: BoxFit.cover,
                  ),
                )
              : Text(
                  _initials(profile.displayName),
                  style: RxTypography.display(
                    28.0,
                    color: Colors.white,
                    weight: FontWeight.w700,
                  ),
                ),
        ),
        PositionedDirectional(
          bottom: 0.0,
          end: 0.0,
          child: GestureDetector(
            onTap: () => _changeAvatarPhoto(context, ref),
            child: Container(
              width: 28.0,
              height: 28.0,
              decoration: BoxDecoration(
                color: colors.primary,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2.0),
              ),
              child: const Icon(
                LucideIcons.camera,
                size: 14.0,
                color: Colors.white,
              ),
            ),
          ),
        ),
          ],
        ),
        const SizedBox(height: 12.0),
        Text(
          profile.displayName,
          textAlign: TextAlign.center,
          style: RxTypography.display(
            19.0,
            color: colors.textPrimary,
            weight: FontWeight.w700,
          ),
        ),
        if (profile.role.isNotEmpty) ...[
          const SizedBox(height: 3.0),
          Text(
            profile.role,
            style: TextStyle(
              fontSize: 12.0,
              color: colors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildStats(
    BuildContext context,
    UserProfileEntity profile,
    CompanyRankingEntity? rank,
  ) {
    final colors = context.rxColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    Widget card(String value, String label) => Expanded(
      child: Container(
        constraints: const BoxConstraints(minHeight: 62.0),
        padding: const EdgeInsets.symmetric(vertical: 6.0),
        decoration: BoxDecoration(
          color: isDark
              ? colors.surface
              : Colors.white.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(18.0),
          boxShadow: [
            BoxShadow(
              color: isDark
                  ? Colors.black.withValues(alpha: 0.24)
                  : const Color(0xFF0A3A6B).withValues(alpha: 0.08),
              blurRadius: 16.0,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              value,
              style: RxTypography.display(
                20.0,
                color: colors.textPrimary,
                weight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 1.0),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.0,
                color: colors.textTertiary,
              ),
            ),
          ],
        ),
      ),
    );

    return Row(
      children: [
        card('${profile.points}', context.l10n.profileCredits),
        const SizedBox(width: 12.0),
        card(rank != null ? '#${rank.myRank}' : '-', context.l10n.profileRank),
        const SizedBox(width: 12.0),
        card('${profile.badges.length}', context.l10n.profileBadges),
      ],
    );
  }

  Widget _buildRanking(BuildContext context, CompanyRankingEntity ranking) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 8.0),
      decoration: _cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.profileCompanyRanking,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
              color: context.rxColors.textTertiary,
            ),
          ),
          const SizedBox(height: 4.0),
          for (final row in ranking.rows)
            _rankRow(
              context,
              row,
              isAfterMe: ranking.rows.any((r) => r.isMe && r.rank < row.rank),
            ),
        ],
      ),
    );
  }

  Widget _rankRow(
    BuildContext context,
    RankingEntryEntity row, {
    bool isAfterMe = false,
  }) {
    final name = row.isMe ? context.l10n.profileYou : row.name;
    final colors = context.rxColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      constraints: const BoxConstraints(minHeight: 44.0),
      margin: const EdgeInsets.only(bottom: 2.0),
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      decoration: row.isMe
          ? BoxDecoration(
              borderRadius: BorderRadius.circular(14.0),
              gradient: LinearGradient(
                colors: isDark
                    ? [
                        colors.primarySoft,
                        colors.primarySoft.withValues(alpha: 0.0),
                      ]
                    : const [Color(0xFFDCEBF8), Color(0x00DCEBF8)],
              ),
            )
          : null,
      child: Row(
        children: [
          SizedBox(
            width: 22.0,
            child: Text(
              '${row.rank}',
              style: RxTypography.display(
                14.0,
                color: row.isMe ? colors.primary : colors.textTertiary,
                weight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8.0),
          Container(
            width: 30.0,
            height: 30.0,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: row.isMe
                  ? colors.primary
                  : (isAfterMe ? const Color(0xFF6F86A6) : _P.cyan),
            ),
            alignment: Alignment.center,
            child: Text(
              row.isMe ? 'Y' : row.initials.substring(0, 1),
              style: const TextStyle(
                fontSize: 12.0,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 10.0),
          Expanded(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.0,
                fontWeight: FontWeight.w500,
                color: colors.textPrimary,
              ),
            ),
          ),
          Text(
            '${row.points}',
            style: RxTypography.display(
              15.0,
              color: colors.primary,
              weight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettings(
    BuildContext context,
    WidgetRef ref,
    UserProfileEntity profile,
  ) {
    final prefs = profile.notificationPreferences;
    final anyOn =
        prefs.newMaterials ||
        prefs.monthlyChallenges ||
        prefs.feedbackReplies ||
        prefs.quizReminders;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 6.0),
      decoration: _cardDecoration(context),
      child: Column(
        children: [
          _settingRow(
            context: context,
            icon: LucideIcons.globe,
            color: const Color(0xFF1E7FD0),
            title: context.l10n.profileLanguage,
            trailing: _chip(context, 'English'),
            onTap: () {},
          ),
          _settingRow(
            context: context,
            icon: LucideIcons.bell,
            color: _P.cyan,
            title: context.l10n.profileNotifications,
            trailing: _chip(
              context,
              anyOn ? context.l10n.profileOn : context.l10n.profileOff,
              filled: anyOn,
            ),
            onTap: () => _showNotificationsSheet(context),
          ),
          _settingRow(
            context: context,
            icon: LucideIcons.moon,
            color: const Color(0xFF5D7390),
            title: context.l10n.profileDarkMode,
            trailing: _chip(
              context,
              _themeLabel(context, ref.watch(themeModeProvider)),
            ),
            onTap: () => _showThemeSheet(context, ref),
          ),
          _settingRow(
            context: context,
            icon: LucideIcons.lifeBuoy,
            color: _P.red,
            title: context.l10n.profileContactMarketing,
            trailing: Icon(
              LucideIcons.chevronRight,
              size: 16.0,
              color: context.rxColors.textTertiary,
            ),
            onTap: () => _showContactMarketingModal(context, ref),
          ),
        ],
      ),
    );
  }

  Widget _chip(BuildContext context, String text, {bool filled = false}) {
    final colors = context.rxColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
      decoration: BoxDecoration(
        color: filled
            ? colors.primary
            : (isDark ? colors.surfaceMuted : const Color(0xFFE6EEF6)),
        borderRadius: BorderRadius.circular(14.0),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.0,
          fontWeight: FontWeight.w600,
          color: filled ? Colors.white : colors.textSecondary,
        ),
      ),
    );
  }

  Widget _settingRow({
    required BuildContext context,
    required IconData icon,
    required Color color,
    required String title,
    required Widget trailing,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14.0),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 53.0),
        child: Row(
          children: [
            Container(
              width: 34.0,
              height: 34.0,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(11.0),
              ),
              child: Icon(icon, size: 16.0, color: Colors.white),
            ),
            const SizedBox(width: 12.0),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 13.0,
                  fontWeight: FontWeight.w500,
                  color: context.rxColors.textPrimary,
                ),
              ),
            ),
            trailing,
          ],
        ),
      ),
    );
  }

  BoxDecoration _cardDecoration(BuildContext context) {
    final colors = context.rxColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      color: isDark ? colors.surface : Colors.white.withValues(alpha: 0.92),
      borderRadius: BorderRadius.circular(22.0),
      boxShadow: [
        BoxShadow(
          color: isDark
              ? Colors.black.withValues(alpha: 0.24)
              : const Color(0xFF0A3A6B).withValues(alpha: 0.08),
          blurRadius: 18.0,
          offset: const Offset(0, 6),
        ),
      ],
    );
  }

  Future<void> _pickOption(
    BuildContext context, {
    required String title,
    required List<(String, bool, VoidCallback)> options,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: RxRadii.borderSheet),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20.0, 20.0, 20.0, 12.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: RxTypography.display(
                  18.0,
                  color: ctx.rxColors.textPrimary,
                  weight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8.0),
              for (final o in options)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    o.$1,
                    style: TextStyle(
                      fontSize: 14.0,
                      fontWeight: FontWeight.w600,
                      color: ctx.rxColors.textPrimary,
                    ),
                  ),
                  trailing: o.$2
                      ? Icon(
                          LucideIcons.check,
                          size: 18.0,
                          color: ctx.rxColors.primary,
                        )
                      : null,
                  onTap: () {
                    Navigator.of(ctx).pop();
                    o.$3();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _themeLabel(BuildContext context, ThemeMode mode) {
    switch (mode) {
      case ThemeMode.dark:
        return context.l10n.profileDark;
      case ThemeMode.light:
        return context.l10n.profileLight;
      case ThemeMode.system:
        return context.l10n.profileAuto;
    }
  }

  void _showThemeSheet(BuildContext context, WidgetRef ref) {
    final current = ref.read(themeModeProvider);
    void choose(ThemeMode m) => ref.read(themeModeProvider.notifier).state = m;
    _pickOption(
      context,
      title: context.l10n.profileDarkMode,
      options: [
        (
          context.l10n.profileAuto,
          current == ThemeMode.system,
          () => choose(ThemeMode.system),
        ),
        (
          context.l10n.profileLight,
          current == ThemeMode.light,
          () => choose(ThemeMode.light),
        ),
        (
          context.l10n.profileDark,
          current == ThemeMode.dark,
          () => choose(ThemeMode.dark),
        ),
      ],
    );
  }

  void _showNotificationsSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: RxRadii.borderSheet),
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final profile = ref.watch(profileControllerProvider).valueOrNull;
          if (profile == null) return const SizedBox.shrink();
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20.0, 20.0, 20.0, 12.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ctx.l10n.notificationPreferences,
                    style: RxTypography.display(
                      18.0,
                      color: ctx.rxColors.textPrimary,
                      weight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10.0),
                  _buildNotificationPrefsCard(
                    ctx,
                    ref,
                    profile.notificationPreferences,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _updateNotificationPref(
    BuildContext context,
    WidgetRef ref,
    NotificationPreferencesEntity nextPrefs,
  ) async {
    final failure = await ref
        .read(profileControllerProvider.notifier)
        .updatePreferences(nextPrefs);
    if (failure != null && context.mounted) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      context.showFailureSnackBar(failure);
    }
  }

  Widget _buildNotificationPrefsCard(
    BuildContext context,
    WidgetRef ref,
    NotificationPreferencesEntity prefs,
  ) {
    final l10n = context.l10n;

    return AppCard(
      child: Column(
        children: [
          _buildSwitchRow(
            title: l10n.prefNewMaterials,
            value: prefs.newMaterials,
            onChanged: (val) => _updateNotificationPref(
              context,
              ref,
              prefs.copyWith(newMaterials: val),
            ),
            context: context,
          ),
          const Divider(height: 1.0),
          _buildSwitchRow(
            title: l10n.prefChallenges,
            value: prefs.monthlyChallenges,
            onChanged: (val) => _updateNotificationPref(
              context,
              ref,
              prefs.copyWith(monthlyChallenges: val),
            ),
            context: context,
          ),
          const Divider(height: 1.0),
          _buildSwitchRow(
            title: l10n.prefFeedbackReplies,
            value: prefs.feedbackReplies,
            onChanged: (val) => _updateNotificationPref(
              context,
              ref,
              prefs.copyWith(feedbackReplies: val),
            ),
            context: context,
          ),
          const Divider(height: 1.0),
          _buildSwitchRow(
            title: l10n.prefQuizReminders,
            value: prefs.quizReminders,
            onChanged: (val) => _updateNotificationPref(
              context,
              ref,
              prefs.copyWith(quizReminders: val),
            ),
            context: context,
          ),
        ],
      ),
    );
  }

  Widget _buildSwitchRow({
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
    required BuildContext context,
  }) {
    final colors = context.rxColors;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(vertical: RxSpacing.s4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              title,
              style: textTheme.bodyMedium?.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeTrackColor: colors.primary.withValues(alpha: 0.5),
            activeThumbColor: colors.primary,
          ),
        ],
      ),
    );
  }

  void _confirmLogout(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.logoutTitle),
        content: Text(l10n.logoutConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              ref.read(authControllerProvider.notifier).logout();
            },
            child: Text(l10n.logoutTitle),
          ),
        ],
      ),
    );
  }

  void _showContactMarketingModal(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final contact = ref.read(appSettingsProvider).valueOrNull?.contactMarketing ??
        const ContactMarketing();
    final textTheme = Theme.of(context).textTheme;
    final colors = context.rxColors;

    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: RxRadii.borderSheet),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.all(RxSpacing.s20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.contactMarketingTitle,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: RxSpacing.s12),
              if (contact.isEmpty)
                Text(
                  l10n.noMaterialAvailableYet,
                  style: textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
                ),
              if (contact.email.isNotEmpty)
                Row(
                  children: [
                    Icon(LucideIcons.mail, size: 18.0, color: colors.primary),
                    const SizedBox(width: RxSpacing.s10),
                    Flexible(
                      child: Text(
                        contact.email,
                        style: textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              if (contact.email.isNotEmpty && contact.phone.isNotEmpty)
                const SizedBox(height: RxSpacing.s8),
              if (contact.phone.isNotEmpty)
                Row(
                  children: [
                    Icon(LucideIcons.phone, size: 18.0, color: colors.primary),
                    const SizedBox(width: RxSpacing.s10),
                    Flexible(
                      child: Text(
                        contact.phone,
                        style: textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: RxSpacing.s16),
              AppButton(
                text: l10n.btnClose,
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _changeAvatarPhoto(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(LucideIcons.camera),
              title: Text(l10n.repVoiceTakePhoto),
              onTap: () => Navigator.of(sheetCtx).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(LucideIcons.image),
              title: Text(l10n.chooseFromGallery),
              onTap: () => Navigator.of(sheetCtx).pop(ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null || !context.mounted) return;

    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 82,
        maxWidth: 800,
      );
      if (picked == null || !context.mounted) return;
      final bytes = await picked.readAsBytes();
      if (!context.mounted) return;
      if (bytes.lengthInBytes > _P.maxAvatarBytes) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('That photo is too large. Choose one under 10 MB.'),
        ));
        return;
      }
      final name = picked.name.isEmpty ? 'avatar.jpg' : picked.name;

      // Visible progress that also blocks a second tap while the upload runs.
      unawaited(showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()),
      ));

      final failure = await ref
          .read(profileControllerProvider.notifier)
          .updateAvatar(bytes, name);
      if (!context.mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      if (failure != null) {
        context.showFailureSnackBar(failure);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Profile photo updated.'),
        ));
      }
    } catch (_) {
      // Picker cancelled or unavailable: leave the profile unchanged.
    }
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    } else if (parts.isNotEmpty && parts[0].isNotEmpty) {
      return parts[0][0].toUpperCase();
    }
    return 'MR';
  }
}
