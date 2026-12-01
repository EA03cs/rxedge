import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../app/l10n/l10n.dart';
import '../../../../app/theme/theme.dart';
import '../../../../core/network/url_resolver.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/material_item_entity.dart';
import '../controllers/library_controller.dart';
import '../widgets/library_empty_state.dart';
import '../widgets/library_skeleton_loader.dart';
import '../widgets/library_v2_widgets.dart';
import 'edetail_viewer_screen.dart';
import 'image_viewer_screen.dart';
import 'pdf_viewer_screen.dart';
import '../../../../core/utils/in_app_document_url.dart';

/// Marketing Hub / Resource Library Screen
/// Matches reference design with 3D Folder header, search, pill shortcuts, and material cards
class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  void _openViewer(BuildContext context, MaterialItemEntity item) {
    if (!item.hasFileUrl &&
        !(item.fileType == MaterialFileType.edetailSlides &&
            item.slides.isNotEmpty)) {
      final l10n = context.l10n;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.noMaterialAvailableYet),
        ),
      );
      return;
    }

    if (item.isExternalOnlineLink) {
      // Never leave the app: Drive/Docs links are converted to a direct file
      // URL and opened in the in-app PDF viewer.
      final resolved = UrlResolver.resolve(item.fileUrl) ?? item.fileUrl!;
      final direct = InAppDocumentUrl.toDirect(resolved);
      Navigator.of(context, rootNavigator: true).push<void>(
        MaterialPageRoute(
          builder: (_) => PdfViewerScreen(
            material: item.copyWith(
              fileUrl: direct,
              fileType: MaterialFileType.pdf,
            ),
          ),
        ),
      );
      return;
    }

    Widget destination;
    switch (item.fileType) {
      case MaterialFileType.pdf:
        destination = PdfViewerScreen(material: item);
        break;
      case MaterialFileType.image:
        destination = ImageViewerScreen(material: item);
        break;
      case MaterialFileType.edetailSlides:
        destination = EdetailViewerScreen(material: item);
        break;
    }

    Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(builder: (_) => destination),
    );
  }

  // ignore: unused_element
  void _showFilterOptions(BuildContext context, WidgetRef ref, LibraryState state) {
    final controller = ref.read(libraryControllerProvider.notifier);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.0)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36.0,
                    height: 4.0,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD4E2EE),
                      borderRadius: BorderRadius.circular(2.0),
                    ),
                  ),
                ),
                const SizedBox(height: 16.0),
                const Text(
                  'Layout & Sort Options',
                  style: TextStyle(
                    fontSize: 17.0,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF142433),
                  ),
                ),
                const SizedBox(height: 14.0),
                ListTile(
                  leading: Icon(
                    state.isGridView ? LucideIcons.list : LucideIcons.layoutGrid,
                    color: const Color(0xFF005CA8),
                  ),
                  title: Text(state.isGridView ? 'Switch to List View' : 'Switch to Grid View'),
                  onTap: () {
                    controller.toggleGridView();
                    Navigator.of(ctx).pop();
                  },
                ),
                const Divider(height: 20.0),
                const Text(
                  'Sort Order',
                  style: TextStyle(
                    fontSize: 14.0,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF455C72),
                  ),
                ),
                ...LibrarySortOption.values.map((sort) {
                  final isSelected = state.sortOption == sort;
                  return ListTile(
                    title: Text(
                      sort == LibrarySortOption.newest
                          ? 'Newest First'
                          : (sort == LibrarySortOption.mostUsed
                              ? 'Most Used'
                              : 'Alphabetical (A-Z)'),
                    ),
                    trailing: isSelected
                        ? const Icon(LucideIcons.check, color: Color(0xFF005CA8), size: 18.0)
                        : null,
                    onTap: () {
                      controller.setSortOption(sort);
                      Navigator.of(ctx).pop();
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.rxColors;
    final l10n = context.l10n;
    final stateAsync = ref.watch(libraryControllerProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ColoredBox(
        color: Colors.transparent,
        child: SafeArea(
          bottom: false,
          child: stateAsync.when(
            loading: () => const Padding(
              padding: EdgeInsetsDirectional.only(top: RxSpacing.s16),
              child: LibrarySkeletonLoader(),
            ),
            error: (error, _) => Center(
              child: SingleChildScrollView(
                padding: const EdgeInsetsDirectional.all(RxSpacing.s24),
                child: ErrorState(
                  title: l10n.errorStateTitle,
                  description: l10n.errorStateDescription,
                  retryText: l10n.retry,
                  onRetry: () => ref.read(libraryControllerProvider.notifier).refresh(),
                ),
              ),
            ),
            data: (state) {
              final items = state.filteredMaterials;
              final controller = ref.read(libraryControllerProvider.notifier);

              return RefreshIndicator(
                color: colors.primary,
                backgroundColor: colors.surface,
                onRefresh: () => controller.refresh(),
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    // 1. Top Bar with Cloud Download / Offline Mode Button (Debug only)
                    if (kDebugMode)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsetsDirectional.fromSTEB(20.0, 10.0, 20.0, 4.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Container(
                                width: 38.0,
                                height: 38.0,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: const Color(0xFFD4E2EE),
                                    width: 1.0,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.04),
                                      blurRadius: 6.0,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: IconButton(
                                  icon: Icon(
                                    state.isOffline ? LucideIcons.cloudOff : LucideIcons.downloadCloud,
                                    size: 18.0,
                                    color: state.isOffline ? colors.warning : const Color(0xFF142433),
                                  ),
                                  padding: EdgeInsets.zero,
                                  tooltip: state.isOffline ? 'Online Mode' : 'Simulate Offline Mode',
                                  onPressed: () {
                                    controller.setOfflineMode(!state.isOffline);
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      const SliverToBoxAdapter(child: SizedBox(height: 8.0)),

                    // 2. Offline Banner if offline
                    if (state.isOffline)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsetsDirectional.fromSTEB(20.0, 0, 20.0, 12.0),
                          child: OfflineBanner(
                            message: l10n.offlineNotice,
                          ),
                        ),
                      ),

                    // 3. v2 Clear Sight header: serif title + short subtitle on the backdrop
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(20.0, 6.0, 20.0, 16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.libraryTitle,
                              style: RxTypography.display(28.0, color: const Color(0xFF00467F)),
                            ),
                            const SizedBox(height: 4.0),
                            Text(
                              'Brochures, visual aids and e-detailed slides. Updated quarterly.',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: colors.textSecondary,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // 4. v2: numbered product step (search, filter chips and the
                    // grid/list header are not part of the v2 page and are not shown;
                    // their widgets and controller state are kept).
                    const SliverToBoxAdapter(
                      child: LibraryV2SectionLabel('1 \u00b7 Select a product'),
                    ),
                    SliverToBoxAdapter(
                      child: LibraryV2ProductPills(
                        selectedProduct: state.selectedProduct,
                        products: state.availableProducts,
                        onSelected: (prod) => controller.setProduct(prod),
                      ),
                    ),
                    const SliverToBoxAdapter(
                      child: LibraryV2SectionLabel('2 \u00b7 Brochures'),
                    ),

                    // 8. Materials Content: Grouped by Sections with "Coming Soon" for empty types
                    ..._buildContentSlivers(
                      context: context,
                      ref: ref,
                      state: state,
                      items: items,
                      l10n: l10n,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  List<Widget> _buildContentSlivers({
    required BuildContext context,
    required WidgetRef ref,
    required LibraryState state,
    required List<MaterialItemEntity> items,
    required AppLocalizations l10n,
  }) {
    final controller = ref.read(libraryControllerProvider.notifier);

    // Empty search or shortcut state
    if (state.searchQuery.trim().isNotEmpty && items.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: LibraryEmptyState(
            searchQuery: state.searchQuery,
            shortcut: state.activeShortcut,
            onReset: () {
              controller.setSearchQuery('');
              controller.setCategory(MaterialCategory.all);
              controller.setProduct(null);
              controller.toggleShortcut(state.activeShortcut);
            },
          ),
        ),
      ];
    }

    if (state.activeShortcut != LibraryShortcut.none && items.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: LibraryEmptyState(
            searchQuery: state.searchQuery,
            shortcut: state.activeShortcut,
            onReset: () {
              controller.setSearchQuery('');
              controller.setCategory(MaterialCategory.all);
              controller.setProduct(null);
              controller.toggleShortcut(state.activeShortcut);
            },
          ),
        ),
      ];
    }

    // Partition materials into 4 core types
    final brochures = items.where((item) {
      final lower = item.title.toLowerCase();
      final isOther = lower.contains('monograph') ||
          lower.contains('clinical study') ||
          item.category == MaterialCategory.marketing;
      if (isOther) return false;
      return item.category == MaterialCategory.brochure ||
          lower.contains('brochure');
    }).toList();

    final visualAids = items.where((item) {
      return item.category == MaterialCategory.visualAid ||
          item.title.toLowerCase().contains('visual aid');
    }).toList();

    final edetail = items.where((item) {
      final lower = item.title.toLowerCase();
      return item.category == MaterialCategory.edetail ||
          item.fileType == MaterialFileType.edetailSlides ||
          lower.contains('e-detail') ||
          lower.contains('slide');
    }).toList();

    final otherMaterials = items.where((item) {
      return !brochures.contains(item) &&
          !visualAids.contains(item) &&
          !edetail.contains(item);
    }).toList();

    final slivers = <Widget>[];

    // Informational Banner for Rohto Aqua when empty
    if (state.selectedProduct == 'Rohto Aqua' && items.isEmpty) {
      slivers.add(
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16.0, 4.0, 16.0, 10.0),
            child: Container(
              padding: const EdgeInsets.all(12.0),
              decoration: BoxDecoration(
                color: const Color(0xFFE6F0F8), // Blue 50
                borderRadius: BorderRadius.circular(10.0),
                border: Border.all(color: const Color(0xFFD4E2EE), width: 1.0),
              ),
              child: Row(
                children: [
                  const Icon(LucideIcons.info, size: 18.0, color: Color(0xFF005CA8)),
                  const SizedBox(width: 10.0),
                  Expanded(
                    child: Text(
                      l10n.rohtoAquaNoMaterials,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF00467F),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final cat = state.selectedCategory;

    // 1. Brochures Section
    if (cat == MaterialCategory.all || cat == MaterialCategory.brochure) {
      slivers.addAll(_buildSectionSlivers(
        context: context,
        ref: ref,
        state: state,
        sectionTitle: l10n.sectionBrochures,
        sectionItems: brochures,
        emptyBadgeText: l10n.statusComingSoon,
        emptyMessage: l10n.brochuresComingSoonDesc,
        emptyIcon: LucideIcons.fileText,
        l10n: l10n,
      ));
    }

    // 2. Visual Aids Section
    if (cat == MaterialCategory.all || cat == MaterialCategory.visualAid) {
      slivers.addAll(_buildSectionSlivers(
        context: context,
        ref: ref,
        state: state,
        sectionTitle: l10n.sectionVisualAids,
        sectionItems: visualAids,
        emptyBadgeText: l10n.statusToDevelopLater,
        emptyMessage: l10n.visualAidsComingSoonDesc,
        emptyIcon: LucideIcons.image,
        l10n: l10n,
      ));
    }

    // 3. E-detailed Slides Section
    if (cat == MaterialCategory.all || cat == MaterialCategory.edetail) {
      slivers.addAll(_buildSectionSlivers(
        context: context,
        ref: ref,
        state: state,
        sectionTitle: l10n.sectionEdetail,
        sectionItems: edetail,
        emptyBadgeText: l10n.statusComingSoon,
        emptyMessage: l10n.edetailComingSoonDesc,
        emptyIcon: LucideIcons.presentation,
        l10n: l10n,
      ));
    }

    // 4. Other Materials Section (Monographs, Clinical Studies, etc.)
    if (otherMaterials.isNotEmpty || cat == MaterialCategory.marketing) {
      slivers.addAll(_buildSectionSlivers(
        context: context,
        ref: ref,
        state: state,
        sectionTitle: l10n.sectionOtherMaterials,
        sectionItems: otherMaterials,
        emptyBadgeText: l10n.statusComingSoon,
        emptyMessage: l10n.noMaterialAvailableYet,
        emptyIcon: LucideIcons.folder,
        l10n: l10n,
      ));
    }

    const months = ['January','February','March','April','May','June','July','August','September','October','November','December'];
    DateTime? latest;
    for (final m in state.allMaterials) {
      if (latest == null || m.updatedAt.isAfter(latest)) latest = m.updatedAt;
    }
    slivers.add(SliverToBoxAdapter(
      child: LibraryV2FooterNote(
        lastUpdateMonth: latest == null ? null : months[latest.month - 1],
      ),
    ));
    return slivers;
  }

  List<Widget> _buildSectionSlivers({
    required BuildContext context,
    required WidgetRef ref,
    required LibraryState state,
    required String sectionTitle,
    required List<MaterialItemEntity> sectionItems,
    required String emptyBadgeText,
    required String emptyMessage,
    required IconData emptyIcon,
    required AppLocalizations l10n,
  }) {
    final isBrochures = sectionTitle == l10n.sectionBrochures;
    return [
      if (!isBrochures)
        SliverToBoxAdapter(child: LibraryV2SectionLabel(sectionTitle)),
      if (sectionItems.isEmpty)
        SliverToBoxAdapter(child: LibraryV2EmptyCard(emptyMessage))
      else
        SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              final item = sectionItems[index];
              return LibraryV2MaterialRow(
                item: item,
                onTap: () => _openViewer(context, item),
              );
            },
            childCount: sectionItems.length,
          ),
        ),
    ];
  }
}
