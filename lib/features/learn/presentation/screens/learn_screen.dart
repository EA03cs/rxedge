import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../app/l10n/l10n.dart';
import '../../../../app/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/learning_entities.dart';
import '../controllers/learn_controller.dart';
import '../widgets/learn_skeleton_loader.dart';
import 'product_learning_screen.dart';

/// Product Navigator (Learn tab), Clear Sight v2 frame 36-4.
///
/// Title and subtitle, search, one card per product (tile, name, meta line,
/// description, three quick links) and a "Not sure which to suggest?" card.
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

  void _showGuide(BuildContext context, List<ProductLearningEntity> products) {
    final l10n = context.l10n;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20.0, 18.0, 20.0, 20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.learnGuideSubtitle(products.length),
                style: RxTypography.display(
                  18.0,
                  color: const Color(0xFF142433),
                ),
              ),
              const SizedBox(height: 12.0),
              for (final p in products)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.name,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF142433),
                        ),
                      ),
                      const SizedBox(height: 2.0),
                      Text(
                        (p.positioning.targetPatient ?? '').isNotEmpty
                            ? p.positioning.targetPatient!
                            : p.therapeuticArea,
                        style: const TextStyle(
                          fontSize: 12.0,
                          height: 1.35,
                          color: Color(0xFF455C72),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final learnAsync = ref.watch(learnControllerProvider);

    return Scaffold(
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
              color: const Color(0xFF005CA8),
              backgroundColor: Colors.white,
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
                    l10n.learnNavTitle,
                    style: RxTypography.display(
                      22.0,
                      color: const Color(0xFF142433),
                    ),
                  ),
                  const SizedBox(height: 3.0),
                  Text(
                    l10n.learnNavSubtitle,
                    style: const TextStyle(
                      fontSize: 10.0,
                      color: Color(0xFF455C72),
                    ),
                  ),
                  const SizedBox(height: 12.0),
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
                            l10n.learnNoMatch(_searchQuery.trim()),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF455C72),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                            child: Text(l10n.learnClearSearch),
                          ),
                        ],
                      ),
                    ),
                  for (final p in _v2Order(filtered)) _ProductCard(product: p),
                  _GuideCard(
                    productCount: products.length,
                    onTap: () => _showGuide(context, products),
                  ),
                ],
              ),
            );
          },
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
      height: 40.0,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999.0),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF142433).withValues(alpha: 0.06),
            blurRadius: 10.0,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          const SizedBox(width: 16.0),
          const Icon(LucideIcons.search, size: 16.0, color: Color(0xFF859CB0)),
          const SizedBox(width: 10.0),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              style: const TextStyle(fontSize: 13.0, color: Color(0xFF142433)),
              decoration: InputDecoration(
                hintText: context.l10n.learnSearchHint,
                hintStyle: const TextStyle(
                  fontSize: 12.0,
                  color: Color(0xFF859CB0),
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

  /// Brand colour from the product's own `brandColor` field (hex), so the
  /// dashboard controls it; falls back to the app blue.
  Color get _brand {
    final hex = (product.brandColor ?? '').replaceAll('#', '').trim();
    final v = int.tryParse(hex.length == 6 ? 'FF$hex' : hex, radix: 16);
    return v == null ? const Color(0xFF005CA8) : Color(v);
  }

  /// "Eye drops · 10 mL": the product's kind and pack size fields.
  String get _meta => [
    (product.kind ?? '').trim(),
    (product.packSize ?? '').trim(),
  ].where((e) => e.isNotEmpty).join(' \u00b7 ');

  String get _blurb {
    final text = (product.productOverview ?? '').trim();
    return text.isNotEmpty ? text : product.therapeuticArea;
  }

  void _open(BuildContext context, int tab) {
    Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            ProductLearningScreen(product: product, initialTab: tab),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 12.0),
      child: Container(
        padding: const EdgeInsetsDirectional.fromSTEB(12.0, 12.0, 12.0, 10.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18.0),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF142433).withValues(alpha: 0.07),
              blurRadius: 14.0,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(12.0),
              onTap: () => _open(context, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 52.0,
                    height: 62.0,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE9F1F8),
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                    alignment: Alignment.center,
                    child: ProductVisual(
                      name: product.name,
                      imageUrl: product.boxImageUrl,
                      brandColor: _brand,
                      height: 50.0,
                    ),
                  ),
                  const SizedBox(width: 12.0),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF142433),
                          ),
                        ),
                        const SizedBox(height: 1.0),
                        Text(
                          _meta,
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: Color(0xFF6B7F92),
                          ),
                        ),
                        const SizedBox(height: 4.0),
                        Text(
                          _blurb,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            height: 1.3,
                            color: Color(0xFF2B3E50),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6.0),
                  const Padding(
                    padding: EdgeInsets.only(top: 20.0),
                    child: Icon(
                      LucideIcons.chevronRight,
                      size: 16.0,
                      color: Color(0xFF859CB0),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10.0),
            Row(
              children: [
                _QuickLink(
                  icon: LucideIcons.eye,
                  label: context.l10n.learnQuickOverview,
                  onTap: () => _open(context, 0),
                ),
                const SizedBox(width: 8.0),
                _QuickLink(
                  icon: LucideIcons.messageSquare,
                  label: context.l10n.learnQuickMessaging,
                  onTap: () => _open(context, 2),
                ),
                const SizedBox(width: 8.0),
                _QuickLink(
                  icon: LucideIcons.helpCircle,
                  label: context.l10n.learnQuickFaq,
                  onTap: () => _open(context, 5),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickLink extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickLink({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: Colors.white,
        shape: const StadiumBorder(side: BorderSide(color: Color(0xFFDDE8F1))),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 12.0, color: _teal),
                const SizedBox(width: 4.0),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: const TextStyle(
                        fontSize: 11.0,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF142433),
                      ),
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
  final int productCount;

  const _GuideCard({required this.onTap, required this.productCount});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.0),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF142433).withValues(alpha: 0.07),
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
                        context.l10n.learnGuideTitle,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF142433),
                        ),
                      ),
                      const SizedBox(height: 1.0),
                      Text(
                        context.l10n.learnGuideSubtitle(productCount),
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: Color(0xFF6B7F92),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  LucideIcons.chevronRight,
                  size: 16.0,
                  color: Color(0xFF859CB0),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
