import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../app/l10n/l10n.dart';
import '../../../../app/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/learning_entities.dart';
import '../controllers/learn_controller.dart';
import '../widgets/learn_skeleton_loader.dart';
import '../widgets/product_guide.dart';
import 'product_learning_screen.dart';

/// Product Navigator (Learn tab), Clear Sight v2 frame 36-4.
///
class LearnScreen extends ConsumerStatefulWidget {
  const LearnScreen({super.key});

  @override
  ConsumerState<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends ConsumerState<LearnScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final learnAsync = ref.watch(learnControllerProvider);

    return RxBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: learnAsync.when(
            loading: () => const Padding(
              padding: EdgeInsetsDirectional.only(top: 16.0),
              child: LearnSkeletonLoader(),
            ),
            error: (err, _) => Center(
              child: Padding(
                padding: const EdgeInsetsDirectional.all(RxSpacing.s24),
                child: ErrorState(
                  title: l10n.errorStateTitle,
                  description: err.toString().replaceAll('Exception: ', ''),
                  retryText: l10n.errorStateRetry,
                  onRetry: () =>
                      ref.read(learnControllerProvider.notifier).refresh(),
                ),
              ),
            ),
            data: (products) {
              if (products.isEmpty) {
                return Center(
                  child: EmptyState(
                    icon: LucideIcons.graduationCap,
                    title: l10n.noLearningModulesTitle,
                    description: l10n.noLearningModulesDesc,
                    actionText: l10n.retry,
                    onAction: () =>
                        ref.read(learnControllerProvider.notifier).refresh(),
                  ),
                );
              }

              final query = _searchQuery.trim().toLowerCase();
              final filtered = products.where((p) {
                return query.isEmpty ||
                    p.name.toLowerCase().contains(query) ||
                    p.therapeuticArea.toLowerCase().contains(query);
              }).toList();

              return RefreshIndicator(
                color: context.rxColors.primary,
                backgroundColor: context.rxColors.surface,
                onRefresh: () =>
                    ref.read(learnControllerProvider.notifier).refresh(),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    20.0,
                    14.0,
                    20.0,
                    120.0,
                  ),
                  children: [
                    Text(
                      context.l10n.learnProductNavigator,
                      style: RxTypography.display(
                        26.0,
                        color: context.rxColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3.0),
                    Text(
                      context.l10n.learnChooseProduct,
                      style: TextStyle(
                        fontSize: 12.0,
                        color: context.rxColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 14.0),
                    _SearchField(
                      controller: _searchController,
                      onChanged: (v) => setState(() => _searchQuery = v),
                    ),
                    const SizedBox(height: 14.0),
                    if (filtered.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24.0),
                        child: Column(
                          children: [
                            Text(
                              context.l10n.learnNoProductsMatch(
                                _searchQuery.trim(),
                              ),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: context.rxColors.textSecondary,
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                              child: Text(context.l10n.learnClearSearch),
                            ),
                          ],
                        ),
                      ),
                    for (final p in _v2Order(filtered))
                      _ProductCard(product: p),
                    _GuideCard(
                      count: products.length,
                      onTap: () => showProductGuide(context),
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
}

class _SearchField extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  const _SearchField({required this.controller, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44.0,
      decoration: BoxDecoration(
        color: context.rxColors.surface,
        borderRadius: BorderRadius.circular(999.0),
        boxShadow: [
          BoxShadow(
            color: context.rxColors.textPrimary.withValues(alpha: 0.06),
            blurRadius: 10.0,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          const SizedBox(width: 16.0),
          Icon(
            LucideIcons.search,
            size: 16.0,
            color: context.rxColors.textTertiary,
          ),
          const SizedBox(width: 10.0),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              style: TextStyle(
                fontSize: 13.0,
                color: context.rxColors.textPrimary,
              ),
              decoration: InputDecoration(
                hintText: context.l10n.learnSearchProducts,
                hintStyle: TextStyle(
                  fontSize: 13.0,
                  color: context.rxColors.textTertiary,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

const Color _teal = Color(0xFF1FA8C9);

class _ProductCard extends StatelessWidget {
  final ProductLearningEntity product;

  const _ProductCard({required this.product});

  Color get _brand {
    final lower = product.name.toLowerCase();
    if (lower.contains('dry aid') || lower.contains('dry-aid')) {
      return const Color(0xFF005CA8);
    }
    if (lower.contains('cool')) return const Color(0xFF0EA5E9);
    if (lower.contains('aqua')) return const Color(0xFF10B981);
    return const Color(0xFF38BDF8);
  }

  @override
  Widget build(BuildContext context) {
    final shot = product.boxImageUrl?.trim().isNotEmpty == true
        ? product.boxImageUrl!.trim()
        : product.packShots
              .map((shot) => shot.imageUrl.trim())
              .where((url) => url.isNotEmpty)
              .firstOrNull;
    final brand = parseBrandColor(product.brandColor) ?? _brand;
    final fallback = ProductVisual(
      name: product.name,
      kind: ProductVisual.parseKind(product.kind),
      brandColor: brand,
      height: 96,
    );
    final colors = context.rxColors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final base = dark ? colors.surface : Colors.white;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: base,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: brand.withValues(alpha: .20)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: AlignmentDirectional.centerStart,
              end: AlignmentDirectional.centerEnd,
              colors: [
                base,
                Color.alphaBlend(
                  brand.withValues(alpha: dark ? .20 : .11),
                  base,
                ),
              ],
              stops: const [.38, 1],
            ),
          ),
          child: InkWell(
            onTap: () => Navigator.of(context, rootNavigator: true).push<void>(
              MaterialPageRoute(
                builder: (_) => ProductLearningScreen(product: product),
              ),
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(10, 10, 18, 10),
              child: Row(
                children: [
                  Flexible(
                    flex: 4,
                    fit: FlexFit.tight,
                    child: SizedBox(
                      height: 104,
                      child: Center(
                        child: shot == null
                            ? fallback
                            : RxNetworkImage(
                                imageUrl: shot,
                                width: double.infinity,
                                height: 104,
                                fit: BoxFit.contain,
                                fallback: fallback,
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 6,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          product.name,
                          style: TextStyle(
                            fontSize: 19,
                            height: 1.2,
                            letterSpacing: -.35,
                            fontWeight: FontWeight.w800,
                            color: colors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          width: 30,
                          height: 3,
                          decoration: BoxDecoration(
                            color: brand,
                            borderRadius: BorderRadius.circular(2),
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
      ),
    );
  }
}

/// v2 lists the three products as Dry Aid, Cool, Aqua.
List<ProductLearningEntity> _v2Order(List<ProductLearningEntity> list) {
  int rank(ProductLearningEntity p) {
    final n = p.name.toLowerCase();
    if (n.contains('dry aid')) return 0;
    if (n.contains('cool')) return 1;
    if (n.contains('aqua')) return 2;
    return 3;
  }

  final sorted = [...list];
  sorted.sort((a, b) => rank(a).compareTo(rank(b)));
  return sorted;
}

class _GuideCard extends StatelessWidget {
  final VoidCallback onTap;

  final int count;
  const _GuideCard({required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.rxColors.surface,
        borderRadius: BorderRadius.circular(18.0),
        boxShadow: [
          BoxShadow(
            color: context.rxColors.textPrimary.withValues(alpha: 0.07),
            blurRadius: 14.0,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18.0),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(12.0),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18.0),
            ),
            child: Row(
              children: [
                Container(
                  width: 34.0,
                  height: 34.0,
                  decoration: BoxDecoration(
                    color: _teal,
                    borderRadius: BorderRadius.circular(10.0),
                  ),
                  child: const Icon(
                    LucideIcons.helpCircle,
                    size: 18.0,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12.0),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l10n.learnNotSure,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: context.rxColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 1.0),
                      Text(
                        context.l10n.learnGuideSubtitle(count),
                        style: TextStyle(
                          fontSize: 10.5,
                          color: context.rxColors.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  LucideIcons.chevronRight,
                  size: 16.0,
                  color: context.rxColors.textTertiary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
