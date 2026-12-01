import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../app/l10n/l10n.dart';
import '../../../../app/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../library/domain/entities/material_item_entity.dart';
import '../../../library/presentation/screens/edetail_viewer_screen.dart';
import '../../../library/presentation/screens/image_viewer_screen.dart';
import '../../../library/presentation/screens/library_screen.dart';
import '../../../library/presentation/screens/pdf_viewer_screen.dart';
import '../../domain/entities/home_dashboard_entity.dart';

/// "What's New" Section
///
/// Features:
/// - List of approved clinical materials recently updated or added
/// - NEW and UPDATED badges using restrained StatusBadge tokens
/// - Tap navigates to the scientific Library
class WhatsNewSection extends StatelessWidget {
  final List<MaterialUpdateEntity> materials;

  const WhatsNewSection({
    super.key,
    required this.materials,
  });

  static void openItem(BuildContext context, MaterialUpdateEntity item) =>
      _openItemViewer(context, item);

  static void _openItemViewer(BuildContext context, MaterialUpdateEntity item) {
    final fileUrl = item.fileUrl?.toLowerCase() ?? '';
    final MaterialFileType fileType;
    if (fileUrl.endsWith('.pdf')) {
      fileType = MaterialFileType.pdf;
    } else if (fileUrl.endsWith('.png') ||
        fileUrl.endsWith('.jpg') ||
        fileUrl.endsWith('.jpeg')) {
      fileType = MaterialFileType.image;
    } else {
      fileType = MaterialFileType.edetailSlides;
    }

    final material = MaterialItemEntity(
      id: item.id,
      title: item.title,
      productName: item.specialty,
      category: MaterialCategory.visualAid,
      fileType: fileType,
      fileSizeBytes: 150000,
      updatedAt: item.updatedAt,
      description: item.specialty,
      fileUrl: item.fileUrl,
      thumbnailUrl: item.thumbnailUrl,
    );

    Widget destination;
    switch (fileType) {
      case MaterialFileType.pdf:
        destination = PdfViewerScreen(material: material);
        break;
      case MaterialFileType.image:
        destination = ImageViewerScreen(material: material);
        break;
      case MaterialFileType.edetailSlides:
        destination = EdetailViewerScreen(material: material);
        break;
    }

    Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(builder: (_) => destination),
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayMaterials = materials.take(3).toList();
    if (displayMaterials.isEmpty) return const SizedBox.shrink();

    final colors = context.rxColors;
    final textTheme = Theme.of(context).textTheme;
    final l10n = context.l10n;

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: RxSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l10n.whatsNew,
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                  letterSpacing: -0.2,
                ),
              ),
              InkWell(
                onTap: () {
                  Navigator.of(context, rootNavigator: true).push<void>(
                    MaterialPageRoute(builder: (_) => const LibraryScreen()),
                  );
                },
                borderRadius: RxRadii.borderBadge,
                child: Padding(
                  padding: const EdgeInsetsDirectional.all(RxSpacing.s4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        l10n.tabLibrary,
                        style: textTheme.labelSmall?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: RxSpacing.s2),
                      Icon(
                        context.chevronForward,
                        size: 14.0,
                        color: colors.primary,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: RxSpacing.s10),
          AppCard(
            padding: EdgeInsetsDirectional.zero,
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: displayMaterials.length,
              separatorBuilder: (context, index) => Divider(
                height: 1.0,
                thickness: RxShadows.hairlineBorderWidth,
                color: colors.border,
              ),
              itemBuilder: (context, index) {
                final item = displayMaterials[index];
                final isNew = item.badgeType == MaterialBadgeType.newRelease;

                return InkWell(
                  onTap: () => _openItemViewer(context, item),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: RxSpacing.s12,
                      vertical: RxSpacing.s10,
                    ),
                    child: Row(
                      children: [
                        if (item.thumbnailUrl?.trim().isNotEmpty == true)
                          RxNetworkImage(
                            imageUrl: item.thumbnailUrl,
                            width: 38.0,
                            height: 38.0,
                            borderRadius: RxRadii.borderBadge,
                            fallbackIcon: LucideIcons.fileText,
                          )
                        else
                          Container(
                            width: 38.0,
                            height: 38.0,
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
                              LucideIcons.fileText,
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
                                item.title,
                                style: textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: colors.textPrimary,
                                  height: 1.25,
                                  fontSize: 13.5,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: RxSpacing.s2),
                              Text(
                                item.specialty,
                                style: textTheme.bodySmall?.copyWith(
                                  color: colors.textSecondary,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: RxSpacing.s8),
                        StatusBadge(
                          label: isNew ? l10n.badgeNew : l10n.badgeUpdated,
                          variant: (isNew && index == 0)
                              ? StatusBadgeVariant.brandRed
                              : StatusBadgeVariant.neutral,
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
}
