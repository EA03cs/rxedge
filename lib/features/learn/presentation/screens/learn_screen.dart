import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../app/l10n/l10n.dart';
import '../../../../app/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/learning_entities.dart';
import '../controllers/learn_controller.dart';
import '../widgets/learn_skeleton_loader.dart';
import 'bookmarks_screen.dart';
import 'product_learning_screen.dart';

/// Smart Learning Hub (Learn Tab)
///
/// Executive Healthcare Redesign:
/// 1. Top Clinical Header Banner:
///    - Luminous gradient background with ambient medical cross bokeh
///    - 3D Open Medical Textbook & glowing caduceus chalice illustration
///    - Live Search Bar allowing real-time product & therapeutic area filtering
/// 2. Redesigned Horizontal Product Cards:
///    - Custom bottom-corner organic waves tailored to each therapeutic area
///    - 16:9 rounded visual thumbnail with "★ Recommended" sapphire overlay
///    - "✔ Completed" / "● In Progress" status badges
///    - Micro-meta with blue play circle & lesson completion counts
///    - ProgressRing with bold percentage & forward chevron
class LearnScreen extends ConsumerStatefulWidget {
  const LearnScreen({super.key});

  @override
  ConsumerState<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends ConsumerState<LearnScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  bool _isSearchFocused = false;
  String _searchQuery = '';
  String _statusFilter = 'All';

  @override
  void initState() {
    super.initState();
    _searchFocusNode.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (mounted) {
      setState(() {
        _isSearchFocused = _searchFocusNode.hasFocus;
      });
    }
  }

  @override
  void dispose() {
    _searchFocusNode.removeListener(_onFocusChange);
    _searchFocusNode.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _showFilterSheet(BuildContext context) {
    final colors = context.rxColors;
    final textTheme = Theme.of(context).textTheme;
    const options = ['All', 'In Progress', 'Completed', 'Not Started'];

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.0)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20.0, 16.0, 20.0, 20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Filter by Progress',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                  if (_statusFilter != 'All')
                    TextButton(
                      onPressed: () {
                        setState(() => _statusFilter = 'All');
                        Navigator.of(sheetCtx).pop();
                      },
                      child: const Text('Reset'),
                    ),
                ],
              ),
              const SizedBox(height: 12.0),
              Wrap(
                spacing: 8.0,
                runSpacing: 8.0,
                children: options.map((opt) {
                  final selected = _statusFilter == opt;
                  return ChoiceChip(
                    label: Text(opt),
                    selected: selected,
                    selectedColor: colors.primarySoft,
                    labelStyle: TextStyle(
                      color: selected ? colors.primary : colors.textSecondary,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                    onSelected: (_) {
                      setState(() => _statusFilter = opt);
                      Navigator.of(sheetCtx).pop();
                    },
                  );
                }).toList(),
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
    final textTheme = Theme.of(context).textTheme;

    final learnAsync = ref.watch(learnControllerProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ColoredBox(
        color: Colors.transparent,
        child: SafeArea(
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
                  onRetry: () => ref.read(learnControllerProvider.notifier).refresh(),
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
                    onAction: () => ref.read(learnControllerProvider.notifier).refresh(),
                  ),
                );
              }

              final query = _searchQuery.trim().toLowerCase();
              final filteredProducts = products.where((p) {
                final matchesQuery = query.isEmpty ||
                    p.name.toLowerCase().contains(query) ||
                    p.therapeuticArea.toLowerCase().contains(query);
                if (!matchesQuery) return false;
                switch (_statusFilter) {
                  case 'Completed':
                    return p.isCompleted;
                  case 'In Progress':
                    return p.isInProgress;
                  case 'Not Started':
                    return p.completedLessonsCount == 0;
                  default:
                    return true;
                }
              }).toList();

              return RefreshIndicator(
                color: const Color(0xFF005CA8),
                backgroundColor: Colors.white,
                onRefresh: () => ref.read(learnControllerProvider.notifier).refresh(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Top Bar: Bookmarks Pill Button
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(20.0, 10.0, 20.0, 2.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          _BookmarksPillButton(
                            onTap: () {
                              Navigator.of(context, rootNavigator: true).push<void>(
                                MaterialPageRoute(builder: (_) => const BookmarksScreen()),
                              );
                            },
                          ),
                        ],
                      ),
                    ),

                    // 2. Hero Header: Title + Subtitle + 3D Illustration
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(20.0, 4.0, 20.0, 14.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  l10n.learnTitle,
                                  style: RxTypography.display(27.0),
                                ),
                                const SizedBox(height: 5.0),
                                const Text(
                                  'Explore our product learning journey and grow your expertise.',
                                  style: TextStyle(
                                    fontSize: 13.0,
                                    color: Color(0xFF455C72),
                                    height: 1.35,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8.0),
                          Image.asset(
                            'assets/images/learn_header_illustration.png',
                            width: 96.0,
                            height: 96.0,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => const SizedBox.shrink(),
                          ),
                        ],
                      ),
                    ),

                    // 3. Search Bar
                    Padding(
                      padding: const EdgeInsetsDirectional.symmetric(horizontal: 16.0),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        height: 52.0,
                        padding: const EdgeInsetsDirectional.fromSTEB(16.0, 4.0, 8.0, 4.0),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(30.0),
                          border: Border.all(
                            color: _isSearchFocused
                                ? const Color(0xFF005CA8)
                                : const Color(0xFFD4E2EE),
                            width: _isSearchFocused ? 1.5 : 1.0,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: _isSearchFocused
                                  ? const Color(0xFF005CA8).withValues(alpha: 0.12)
                                  : const Color(0xFF00386E).withValues(alpha: 0.05),
                              blurRadius: _isSearchFocused ? 14.0 : 10.0,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Icon(
                              LucideIcons.search,
                              size: 19.0,
                              color: _isSearchFocused
                                  ? const Color(0xFF005CA8)
                                  : const Color(0xFF455C72),
                            ),
                            const SizedBox(width: 12.0),
                            Expanded(
                              child: TextField(
                                controller: _searchController,
                                focusNode: _searchFocusNode,
                                textAlignVertical: TextAlignVertical.center,
                                onChanged: (val) {
                                  setState(() {
                                    _searchQuery = val;
                                  });
                                },
                                style: const TextStyle(
                                  fontSize: 14.0,
                                  color: Color(0xFF142433),
                                  fontWeight: FontWeight.w500,
                                ),
                                decoration: const InputDecoration(
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  errorBorder: InputBorder.none,
                                  disabledBorder: InputBorder.none,
                                  focusedErrorBorder: InputBorder.none,
                                  isDense: true,
                                  contentPadding: EdgeInsets.zero,
                                  hintText: 'Search products, monographs, trials...',
                                  hintStyle: TextStyle(
                                    color: Color(0xFF859CB0),
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ),
                            ),
                            if (_searchQuery.isNotEmpty)
                              GestureDetector(
                                onTap: () {
                                  _searchController.clear();
                                  setState(() {
                                    _searchQuery = '';
                                  });
                                },
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 6.0),
                                  child: Icon(
                                    LucideIcons.x,
                                    size: 18.0,
                                    color: Color(0xFF455C72),
                                  ),
                                ),
                              ),
                            GestureDetector(
                              onTap: () => _showFilterSheet(context),
                              child: Container(
                                width: 36.0,
                                height: 36.0,
                                decoration: BoxDecoration(
                                  color: (_isSearchFocused ||
                                          _statusFilter != 'All')
                                      ? const Color(0xFF005CA8)
                                      : const Color(0xFFEAF1F7),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: (_isSearchFocused ||
                                            _statusFilter != 'All')
                                        ? const Color(0xFF005CA8)
                                        : const Color(0xFFD4E2EE),
                                    width: 1.0,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Icon(
                                  LucideIcons.slidersHorizontal,
                                  size: 16.0,
                                  color: (_isSearchFocused ||
                                          _statusFilter != 'All')
                                      ? Colors.white
                                      : const Color(0xFF005CA8),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14.0),

                    // 4. Products List
                    Expanded(
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          16.0,
                          0.0,
                          16.0,
                          24.0,
                        ),
                        children: [
                          // Section Subtitle & Count
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  'Detailing Modules (${filteredProducts.length})',
                                  style: const TextStyle(
                                    color: Color(0xFF455C72),
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ),
                              if (_statusFilter != 'All')
                                GestureDetector(
                                  onTap: () =>
                                      setState(() => _statusFilter = 'All'),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10.0,
                                      vertical: 4.0,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE6F0F8),
                                      borderRadius: BorderRadius.circular(999.0),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          _statusFilter,
                                          style: const TextStyle(
                                            color: Color(0xFF005CA8),
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(width: 4.0),
                                        const Icon(
                                          LucideIcons.x,
                                          size: 12.0,
                                          color: Color(0xFF005CA8),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10.0),

                          if (filteredProducts.isEmpty) ...[
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 40.0),
                              child: Center(
                                child: Column(
                                  children: [
                                    const Icon(
                                      LucideIcons.searchX,
                                      size: 40.0,
                                      color: Color(0xFF859CB0),
                                    ),
                                    const SizedBox(height: 12.0),
                                    Text(
                                      _searchQuery.isNotEmpty
                                          ? 'No products match "$_searchQuery"'
                                          : 'No products in "$_statusFilter"',
                                      style: textTheme.bodyMedium?.copyWith(
                                        color: const Color(0xFF455C72),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 8.0),
                                    TextButton(
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() {
                                          _searchQuery = '';
                                          _statusFilter = 'All';
                                        });
                                      },
                                      child: Text(
                                        _searchQuery.isNotEmpty
                                            ? 'Clear search'
                                            : 'Reset filter',
                                        style: const TextStyle(
                                          color: Color(0xFF005CA8),
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ] else ...[
                            ...filteredProducts.map(
                              (product) => _ProductCard(product: product),
                            ),
                          ],
                        ],
                      ),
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

class _BookmarksPillButton extends ConsumerWidget {
  final VoidCallback onTap;

  const _BookmarksPillButton({required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = context.rxColors;
    final textTheme = Theme.of(context).textTheme;
    final bookmarks = ref.watch(bookmarkedLessonsProvider);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999.0),
      child: Container(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: RxSpacing.s12,
          vertical: RxSpacing.s6,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(999.0),
          border: Border.all(
            color: const Color(0xFFD4E2EE),
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 4.0,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.bookmark, size: 13.0, color: colors.textSecondary),
            const SizedBox(width: RxSpacing.s6),
            Text(
              l10n.bookmarksLabel,
              style: textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: colors.textSecondary,
              ),
            ),
            if (bookmarks.isNotEmpty) ...[
              const SizedBox(width: RxSpacing.s6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5.0, vertical: 1.0),
                decoration: BoxDecoration(
                  color: colors.primary,
                  borderRadius: BorderRadius.circular(999.0),
                ),
                child: Text(
                  '${bookmarks.length}',
                  style: textTheme.labelSmall?.copyWith(
                    color: Colors.white,
                    fontSize: 10.0,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Product card (Clear Sight v2): product tile, name, area, three quick
/// links that open the product page on a given tab, and one progress line.
class _ProductCard extends StatelessWidget {
  final ProductLearningEntity product;

  const _ProductCard({required this.product});

  Color _brandColor(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('dry aid') || lower.contains('dry-aid')) {
      return const Color(0xFF005CA8);
    }
    if (lower.contains('cool')) return const Color(0xFF0EA5E9);
    if (lower.contains('aqua')) return const Color(0xFF10B981);
    return const Color(0xFF38BDF8);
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
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final brand = _brandColor(product.name);
    final progressLine = product.totalLessonsCount > 0
        ? l10n.lessonsCompleted(
            product.completedLessonsCount,
            product.totalLessonsCount,
          )
        : 'Modules in prep';

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: RxSpacing.s12),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.0),
          border: Border.all(
            color: const Color(0xFFD4E2EE).withValues(alpha: 0.8),
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF142433).withValues(alpha: 0.05),
              blurRadius: 12.0,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.all(12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(12.0),
                onTap: () => _open(context, 0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 64.0,
                      height: 64.0,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE6F0F8),
                        borderRadius: BorderRadius.circular(12.0),
                      ),
                      alignment: Alignment.center,
                      child: ProductVisual(
                        name: product.name,
                        imageUrl: product.boxImageUrl,
                        brandColor: brand,
                        height: 52.0,
                      ),
                    ),
                    const SizedBox(width: RxSpacing.s12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: RxTypography.display(
                              16.0,
                              color: const Color(0xFF142433),
                            ),
                          ),
                          const SizedBox(height: 2.0),
                          Text(
                            product.therapeuticArea,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall?.copyWith(
                              color: const Color(0xFF455C72),
                              fontSize: 12.0,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: RxSpacing.s6),
                    const Icon(
                      LucideIcons.chevronRight,
                      size: 18.0,
                      color: Color(0xFF859CB0),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: RxSpacing.s12),
              Row(
                children: [
                  _QuickLink(
                    icon: LucideIcons.eye,
                    label: 'Positioning',
                    onTap: () => _open(context, 0),
                  ),
                  const SizedBox(width: RxSpacing.s8),
                  _QuickLink(
                    icon: LucideIcons.messageSquare,
                    label: 'Competitive',
                    onTap: () => _open(context, 1),
                  ),
                  const SizedBox(width: RxSpacing.s8),
                  _QuickLink(
                    icon: LucideIcons.helpCircle,
                    label: 'FAQs',
                    onTap: () => _open(context, 2),
                  ),
                ],
              ),
              const SizedBox(height: RxSpacing.s8),
              Text(
                progressLine,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelSmall?.copyWith(
                  color: const Color(0xFF455C72),
                  fontSize: 11.0,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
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
        shape: const StadiumBorder(
          side: BorderSide(color: Color(0xFFD4E2EE)),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 6.0,
              vertical: 8.0,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 13.0, color: const Color(0xFF005CA8)),
                const SizedBox(width: 4.0),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF142433),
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
