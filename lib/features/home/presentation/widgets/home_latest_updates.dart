import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../app/l10n/l10n.dart';
import '../../../../app/theme/theme.dart';
import '../../../../core/components/status_badge.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/rx_network_image.dart';
import '../../data/repositories/home_repository_impl.dart';
import '../../domain/entities/home_dashboard_entity.dart';
import 'home_material_opener.dart';
import 'home_targets.dart';

/// Home "Latest updates": the newest materials (including re-issued editions)
/// and dashboard announcements, newest first. Nothing renders when empty.
class HomeLatestUpdatesSection extends ConsumerWidget {
  final List<HomeUpdateEntity> updates;

  const HomeLatestUpdatesSection({super.key, required this.updates});

  static const int maxItems = 5;

  void _open(BuildContext context, WidgetRef ref, HomeUpdateEntity update) {
    if (update.isMaterial) {
      unawaited(ref.read(homeRepositoryProvider).recordMaterialOpen(update.id));
      unawaited(openHomeMaterial(
        context,
        id: update.id,
        title: update.title,
        fileUrl: update.fileUrl,
        thumbnailUrl: update.imageUrl,
        productName: update.productName,
        mimeType: update.mimeType,
        updatedAt: update.occurredAt,
      ));
      return;
    }
    openHomeTarget(
      context,
      ref,
      targetType: update.targetType,
      targetId: update.targetId,
      targetRoute: update.targetRoute,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visible = updates.take(maxItems).toList();
    if (visible.isEmpty) return const SizedBox.shrink();

    final colors = context.rxColors;
    final textTheme = Theme.of(context).textTheme;
    final l10n = context.l10n;

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: RxSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l10n.homeLatestUpdates,
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: RxSpacing.s10),
          AppCardSurface(
            child: Column(
              children: [
                for (var i = 0; i < visible.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1.0,
                      thickness: RxShadows.hairlineBorderWidth,
                      color: colors.border,
                    ),
                  _UpdateRow(
                    update: visible[i],
                    onTap: () => _open(context, ref, visible[i]),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _UpdateRow extends StatelessWidget {
  final HomeUpdateEntity update;
  final VoidCallback onTap;

  const _UpdateRow({required this.update, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.rxColors;
    final textTheme = Theme.of(context).textTheme;
    final l10n = context.l10n;

    final String meta;
    if (update.isMaterial) {
      final parts = <String>[
        if ((update.productName ?? '').trim().isNotEmpty) update.productName!,
        if (update.occurredAt != null)
          Formatters.formatDate(update.occurredAt!, format: 'd MMM'),
      ];
      meta = parts.join(' · ');
    } else {
      meta = update.subtitle ?? '';
    }

    final badge = update.isAnnouncement
        ? l10n.homeAnnouncementBadge
        : (update.isNewEdition ? l10n.homeNewEdition : l10n.badgeNew);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: RxSpacing.s12,
          vertical: RxSpacing.s10,
        ),
        child: Row(
          children: [
            if ((update.imageUrl ?? '').trim().isNotEmpty)
              RxNetworkImage(
                imageUrl: update.imageUrl,
                width: 40.0,
                height: 40.0,
                borderRadius: RxRadii.borderBadge,
                fallbackIcon: update.isAnnouncement
                    ? LucideIcons.megaphone
                    : LucideIcons.fileText,
              )
            else
              Container(
                width: 40.0,
                height: 40.0,
                decoration: BoxDecoration(
                  color: colors.surfaceMuted,
                  borderRadius: RxRadii.borderBadge,
                  border: Border.all(
                    color: colors.border,
                    width: RxShadows.hairlineBorderWidth,
                  ),
                ),
                alignment: Alignment.center,
                child: Icon(
                  update.isAnnouncement
                      ? LucideIcons.megaphone
                      : LucideIcons.fileText,
                  size: 18.0,
                  color: colors.primary,
                ),
              ),
            const SizedBox(width: RxSpacing.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    update.title,
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colors.textPrimary,
                      height: 1.25,
                      fontSize: 13.5,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (meta.trim().isNotEmpty) ...[
                    const SizedBox(height: RxSpacing.s2),
                    Text(
                      meta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: RxSpacing.s8),
            StatusBadge(
              label: badge,
              variant: update.isAnnouncement
                  ? StatusBadgeVariant.info
                  : (update.isNewEdition
                      ? StatusBadgeVariant.brandRed
                      : StatusBadgeVariant.neutral),
            ),
          ],
        ),
      ),
    );
  }
}

/// Flat card surface with the 1px hairline border used across Home.
class AppCardSurface extends StatelessWidget {
  final Widget child;

  const AppCardSurface({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final colors = context.rxColors;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: RxRadii.borderCard,
        border: Border.all(
          color: colors.border,
          width: RxShadows.hairlineBorderWidth,
        ),
      ),
      child: ClipRRect(
        borderRadius: RxRadii.borderCard,
        child: child,
      ),
    );
  }
}
