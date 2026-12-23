import 'package:flutter/material.dart';
import '../../../../app/l10n/l10n.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../app/theme/theme.dart';
import '../../../../core/network/url_resolver.dart';
import '../../../../core/utils/in_app_document_url.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../library/domain/entities/material_item_entity.dart';
import '../../../library/presentation/screens/pdf_viewer_screen.dart';
import '../screens/product_clip_screen.dart';
import '../../domain/entities/learning_entities.dart';

Color _blue(BuildContext context) => context.rxColors.primary;
Color _ink(BuildContext context) => context.rxColors.textPrimary;
Color _muted(BuildContext context) => context.rxColors.textTertiary;
Color _body(BuildContext context) => context.rxColors.textPrimary;

/// Section chips, in the order of the Product Navigator sheet.
const productPageSections = <String>[
  'Overview',
  'Positioning',
  'Messaging',
  'Benefits',
  'Studies',
  'FAQ',
];

/// Product page from Clear Sight v2 (frames 36-5, 36-6, 36-7): a hero card, a
/// row of section chips and one scrolling column of cards.
class ProductPageV2 extends StatefulWidget {
  final ProductLearningEntity product;
  final int initialSection;
  final bool isLoadingDetails;
  final VoidCallback onLessons;
  final ValueChanged<int>? onSectionChanged;

  const ProductPageV2({
    super.key,
    required this.product,
    required this.onLessons,
    this.onSectionChanged,
    this.initialSection = 0,
    this.isLoadingDetails = false,
  });

  @override
  State<ProductPageV2> createState() => _ProductPageV2State();
}

class _ProductPageV2State extends State<ProductPageV2> {
  final _scroll = ScrollController();
  final _keys = List.generate(productPageSections.length, (_) => GlobalKey());
  late int _active = widget.initialSection.clamp(
    0,
    productPageSections.length - 1,
  );
  int _openFaq = 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_active != 0) {
        _jump(_active);
      } else {
        widget.onSectionChanged?.call(0);
      }
    });
  }

  @override
  void didUpdateWidget(covariant ProductPageV2 oldWidget) {
    super.didUpdateWidget(oldWidget);
    final loadedDetailsForInitialTab =
        (widget.initialSection == 4 &&
            oldWidget.product.supportingStudies.isEmpty &&
            widget.product.supportingStudies.isNotEmpty) ||
        (widget.initialSection == 5 &&
            oldWidget.product.faqs.isEmpty &&
            widget.product.faqs.isNotEmpty);
    if (loadedDetailsForInitialTab && _active == widget.initialSection) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _jump(widget.initialSection),
      );
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final top = _scroll.position.pixels;
    final max = _scroll.position.maxScrollExtent;
    var best = 0;
    for (var i = 0; i < _keys.length; i++) {
      final ctx = _keys[i].currentContext;
      final box = ctx?.findRenderObject() as RenderBox?;
      final scrollBox =
          _scroll.position.context.storageContext.findRenderObject()
              as RenderBox?;
      if (box == null || scrollBox == null || !box.attached) continue;
      final dy = box.localToGlobal(Offset.zero, ancestor: scrollBox).dy;
      if (dy <= 90) best = i;
    }
    if (max > 0 && top >= max - 4) best = _lastVisibleSection();
    if (best != _active && !_jumping) {
      setState(() => _active = best);
      widget.onSectionChanged?.call(best);
    }
  }

  int _lastVisibleSection() {
    for (var i = _keys.length - 1; i >= 0; i--) {
      if (_keys[i].currentContext != null) return i;
    }
    return 0;
  }

  bool _jumping = false;
  Future<void> _jump(int i) async {
    if (!mounted) return;
    widget.onSectionChanged?.call(i);
    setState(() => _active = i);
    final ctx = _keys[i].currentContext;
    if (ctx == null) return;
    _jumping = true;
    await Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
      alignment: 0.0,
    );
    _jumping = false;
  }

  /// "Eye drops · 10 mL": the product's kind and pack size fields.
  String get _meta => [
        (widget.product.kind ?? '').trim(),
        (widget.product.packSize ?? '').trim(),
      ].where((e) => e.isNotEmpty).join(' \u00b7 ');

  String get _tech => (widget.product.technologyTag ?? '').trim();

  String? _resolveOpenableStudyUrl(String rawUrl) {
    final raw = rawUrl.trim();
    if (raw.isEmpty) return null;
    final isAbsolute = raw.startsWith('http://') || raw.startsWith('https://');
    final isServerPath = raw.startsWith('/') || raw.startsWith('uploads/');
    if (!isAbsolute && !isServerPath) return null;
    final url = UrlResolver.resolve(raw) ?? '';
    return (url.startsWith('http://') || url.startsWith('https://'))
        ? url
        : null;
  }

  Future<void> _openStudy(SupportingStudyEntity s) async {
    final url = _resolveOpenableStudyUrl(s.fileUrl);
    if (url == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.learnFileNotAvailable),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }
    final material = MaterialItemEntity(
      id: s.id,
      title: s.title,
      productName: widget.product.name,
      category: MaterialCategory.edetail,
      fileType: MaterialFileType.pdf,
      fileSizeBytes: 0,
      updatedAt: DateTime.now(),
      description: s.title,
      fileUrl: InAppDocumentUrl.toDirect(url),
    );
    await Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(builder: (_) => PdfViewerScreen(material: material, studyProductId: widget.product.id)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final pos = p.positioning;
    final overview = (p.productOverview ?? '').trim();
    final patient = (pos.targetPatient ?? '').trim().isNotEmpty
        ? pos.targetPatient!.trim()
        : pos.targetDoctors.join(', ');
    final faqs = [...p.faqs]
      ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
    final studies = [...p.supportingStudies]
      ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
    final shots = [...p.packShots]
      ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));

    return Column(
      children: [
        _header(context),
        Expanded(
          child: SingleChildScrollView(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _hero(p, shots),
                const SizedBox(height: 12),
                _chips(),
                const SizedBox(height: 12),
                _card(
                  0,
                  'PRODUCT OVERVIEW',
                  overview.isEmpty ? null : _text(overview),
                ),
                _card(0, 'PACK SHOT', _packShots(p, shots), key: false),
                _card(1, 'KEY POSITIONING', _text(pos.effectiveKeyPositioning)),
                _card(
                  1,
                  'TARGET PATIENT',
                  patient.isEmpty ? null : _text(patient),
                  key: false,
                ),
                _card(
                  2,
                  'KEY MESSAGING',
                  pos.keyMessaging.isEmpty ? null : _bullets(pos.keyMessaging),
                ),
                _card(
                  3,
                  'KEY BENEFITS',
                  pos.keyBenefits.isEmpty ? null : _bullets(pos.keyBenefits),
                ),
                _card(
                  4,
                  'SUPPORTING STUDIES',
                  _studiesContent(studies),
                ),
                _card(
                  5,
                  'FAQ \u00b7 ${faqs.length} QUESTIONS',
                  _faqsContent(faqs),
                ),
                if (p.competitors.isNotEmpty)
                  _card(
                    5,
                    'COMPETITIVE HANDLING',
                    _competitors(p.competitors),
                    key: false,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _circle(IconData icon, VoidCallback? onTap, {String? tooltip}) {
    return Tooltip(
      message: tooltip ?? '',
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: context.rxColors.surface,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: _ink(context).withValues(alpha: 0.08),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Icon(icon, size: 18, color: _ink(context)),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Row(
        children: [
          _circle(
            LucideIcons.chevronLeft,
            () => Navigator.of(context).maybePop(),
            tooltip: context.l10n.learnBack,
          ),
          Expanded(
            child: Text(
              context.l10n.learnProductNavigator,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: _ink(context),
              ),
            ),
          ),
          _circle(
            LucideIcons.listOrdered,
            widget.onLessons,
            tooltip: context.l10n.learnLessons,
          ),
        ],
      ),
    );
  }

  /// The product's optional short clip. Hidden when the product has none, so a
  /// product without a clip looks exactly as it did before.
  String get _clipUrl => (widget.product.videoUrl ?? '').trim();

  bool get _hasClip => _clipUrl.isNotEmpty;

  Future<void> _openClip() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProductClipScreen(
          productName: widget.product.name,
          videoUrl: _clipUrl,
        ),
      ),
    );
  }

  Color _brandColor(BuildContext context, ProductLearningEntity p) {
    final n = p.name.toLowerCase();
    return n.contains('cool')
        ? const Color(0xFF0EA5E9)
        : n.contains('aqua')
        ? context.rxColors.success
        : _blue(context);
  }

  List<_PackShotEntry> _packShotEntries(
    BuildContext context,
    List<ProductPackShotEntity> shots,
  ) {
    final labels = ['Front', context.l10n.learnBack];
    final count = shots.isEmpty ? 2 : shots.length.clamp(1, 2);
    return [
      for (var i = 0; i < count; i++)
        (url: shots.isEmpty ? null : shots[i].imageUrl, label: labels[i]),
    ];
  }

  void _openPackShotGallery(
    ProductLearningEntity p,
    List<ProductPackShotEntity> shots, {
    int initialIndex = 0,
  }) {
    final entries = _packShotEntries(context, shots);
    Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => _PackShotGalleryScreen(
          product: p,
          brandColor: _brandColor(context, p),
          entries: entries,
          initialIndex: initialIndex,
        ),
      ),
    );
  }

  Widget _hero(ProductLearningEntity p, List<ProductPackShotEntity> shots) {
    final brand = _brandColor(context, p);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _cardDeco(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
        children: [
          Material(
            color: context.rxColors.surfaceMuted,
            borderRadius: BorderRadius.circular(12),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => _openPackShotGallery(p, shots, initialIndex: 0),
              child: SizedBox(
                width: 52,
                height: 62,
                child: Center(
                  child: ProductVisual(
                    name: p.name,
                    imageUrl: p.boxImageUrl,
                    kind: ProductVisual.parseKind(p.kind),
                    brandColor: brand,
                    height: 50,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: RxTypography.display(19, color: _ink(context)),
                ),
                const SizedBox(height: 2),
                Text(
                  _meta,
                  style: TextStyle(fontSize: 11.5, color: _muted(context)),
                ),
                if (_tech.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: context.rxColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      _tech,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: context.rxColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
          if (_hasClip) ...[
            const SizedBox(height: 10),
            _clipButton(),
          ],
        ],
      ),
    );
  }

  Widget _clipButton() {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: _openClip,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: _blue(context),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(LucideIcons.play, size: 15, color: Colors.white),
            SizedBox(width: 8),
            Flexible(
              child: Text(
                'Watch product clip',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chips() {
    return SizedBox(
      height: 32,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: productPageSections.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final on = i == _active;
          return InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: () => _jump(i),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: on ? _blue(context) : context.rxColors.surface,
                borderRadius: BorderRadius.circular(999),
                boxShadow: on
                    ? null
                    : [
                        BoxShadow(
                          color: _ink(context).withValues(alpha: 0.06),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
              ),
              child: Text(
                productPageSections[i],
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: on ? Colors.white : _body(context),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  BoxDecoration _cardDeco() => BoxDecoration(
    color: context.rxColors.surface,
    borderRadius: BorderRadius.circular(16),
    boxShadow: [
      BoxShadow(
        color: _ink(context).withValues(alpha: 0.07),
        blurRadius: 14,
        offset: const Offset(0, 4),
      ),
    ],
  );

  /// A section card. [key] false means the card does not own the chip anchor
  /// (only the first card of each section does).
  Widget _card(int section, String label, Widget? child, {bool key = true}) {
    if (child == null) return const SizedBox.shrink();
    return Padding(
      key: key ? _keys[section] : null,
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: _cardDeco(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: _muted(context),
              ),
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }

  Widget _text(String t) =>
      Text(t, style: TextStyle(fontSize: 12, height: 1.45, color: _body(context)));

  Widget _bullets(List<String> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final t in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 6, right: 8),
                  child: CircleAvatar(radius: 2.5, backgroundColor: _blue(context)),
                ),
                Expanded(
                  child: Text(
                    t,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      color: _body(context),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _packShots(
    ProductLearningEntity p,
    List<ProductPackShotEntity> shots,
  ) {
    final entries = _packShotEntries(context, shots);
    Widget tile(int index, _PackShotEntry entry) => Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => _openPackShotGallery(p, shots, initialIndex: index),
        child: Column(
          children: [
            Container(
              height: 64,
              width: double.infinity,
              decoration: BoxDecoration(
                color: context.rxColors.surfaceMuted,
                borderRadius: BorderRadius.circular(10),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (entry.url == null)
                    ProductVisual(
                      name: p.name,
                      imageUrl: p.boxImageUrl,
                      kind: ProductVisual.parseKind(p.kind),
                      height: 56,
                    )
                  else
                    RxNetworkImage(
                      imageUrl: entry.url!,
                      height: 60,
                      fit: BoxFit.contain,
                      fallbackIcon: LucideIcons.packageCheck,
                    ),
                  Positioned(
                    top: 5,
                    right: 5,
                    child: Icon(
                      LucideIcons.maximize2,
                      size: 11,
                      color: _muted(context).withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              entry.label,
              style: TextStyle(fontSize: 9.5, color: _muted(context)),
            ),
          ],
        ),
      ),
    );
    return Row(
      children: [
        for (var i = 0; i < entries.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          tile(i, entries[i]),
        ],
      ],
    );
  }

  Widget _studiesContent(List<SupportingStudyEntity> studies) {
    if (studies.isEmpty) {
      return Text(
        widget.isLoadingDetails
            ? 'Loading supporting studies...'
            : 'No supporting studies available yet.',
        style: TextStyle(fontSize: 12, color: _muted(context)),
      );
    }
    return _studies(studies);
  }

  Widget _studies(List<SupportingStudyEntity> studies) {
    return Column(
      children: [
        for (var i = 0; i < studies.length; i++) ...[
          if (i > 0) const Divider(height: 14, thickness: 0.5),
          InkWell(
            onTap: () => _openStudy(studies[i]),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: studies[i].studyType.contains('slide')
                        ? _blue(context)
                        : context.rxColors.textSecondary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    studies[i].studyType.contains('slide')
                        ? LucideIcons.monitor
                        : LucideIcons.fileText,
                    size: 14,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        studies[i].title,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _ink(context),
                        ),
                      ),
                      Text(
                        studies[i].studyType.contains('slide')
                            ? 'Slides'
                            : 'PDF',
                        style: TextStyle(fontSize: 10, color: _muted(context)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _faqsContent(List<ProductFaqEntity> faqs) {
    if (faqs.isEmpty) {
      return Text(
        widget.isLoadingDetails
            ? 'Loading FAQs...'
            : context.l10n.noFaqsAvailable,
        style: TextStyle(fontSize: 12, color: _muted(context)),
      );
    }
    return _faqs(faqs);
  }

  Widget _faqs(List<ProductFaqEntity> faqs) {
    return Column(
      children: [
        for (var i = 0; i < faqs.length; i++) ...[
          if (i > 0) const Divider(height: 12, thickness: 0.5),
          InkWell(
            onTap: () => setState(() => _openFaq = _openFaq == i ? -1 : i),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${i + 1}. ${faqs[i].question}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _ink(context),
                        ),
                      ),
                    ),
                    Icon(
                      _openFaq == i
                          ? LucideIcons.chevronDown
                          : LucideIcons.chevronRight,
                      size: 14,
                      color: _muted(context),
                    ),
                  ],
                ),
                if (_openFaq == i) ...[
                  const SizedBox(height: 4),
                  Text(
                    faqs[i].answer,
                    style: TextStyle(
                      fontSize: 11,
                      height: 1.4,
                      color: _muted(context),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _competitors(List<CompetitorComparisonEntity> list) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final c in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  c.competitorName,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _ink(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  context.l10n.learnTheySay(c.theirClaim),
                  style: TextStyle(fontSize: 11, color: _muted(context)),
                ),
                const SizedBox(height: 2),
                Text(
                  c.howToRespond,
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.4,
                    color: _body(context),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

typedef _PackShotEntry = ({String? url, String label});

class _PackShotGalleryScreen extends StatefulWidget {
  final ProductLearningEntity product;
  final Color brandColor;
  final List<_PackShotEntry> entries;
  final int initialIndex;

  const _PackShotGalleryScreen({
    required this.product,
    required this.brandColor,
    required this.entries,
    required this.initialIndex,
  });

  @override
  State<_PackShotGalleryScreen> createState() => _PackShotGalleryScreenState();
}

class _PackShotGalleryScreenState extends State<_PackShotGalleryScreen> {
  late final PageController _pageController;
  late final TransformationController _zoomController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, widget.entries.length - 1);
    _pageController = PageController(initialPage: _currentIndex);
    _zoomController = TransformationController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _zoomController.dispose();
    super.dispose();
  }

  void _resetZoom() {
    _zoomController.value = Matrix4.identity();
  }

  void _selectPage(int index) {
    if (index == _currentIndex) return;
    _resetZoom();
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.rxColors;
    final current = widget.entries[_currentIndex];

    return RxBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                child: Row(
                  children: [
                    Tooltip(
                      message: context.l10n.learnBack,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => Navigator.of(context).maybePop(),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: colors.surface,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: colors.textPrimary.withValues(alpha: 0.08),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Icon(
                            LucideIcons.x,
                            size: 18,
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.product.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: colors.textPrimary,
                            ),
                          ),
                          Text(
                            current.label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: colors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Tooltip(
                      message: context.l10n.resetZoom,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: _resetZoom,
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: colors.surface,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: colors.textPrimary.withValues(alpha: 0.08),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Icon(
                            LucideIcons.rotateCcw,
                            size: 16,
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: widget.entries.length,
                  onPageChanged: (index) {
                    _resetZoom();
                    setState(() => _currentIndex = index);
                  },
                  itemBuilder: (context, index) {
                    final entry = widget.entries[index];
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                      child: Container(
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: colors.textPrimary.withValues(alpha: 0.08),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: GestureDetector(
                          onDoubleTap: _resetZoom,
                          child: InteractiveViewer(
                            transformationController: _zoomController,
                            minScale: 0.8,
                            maxScale: 4.5,
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: entry.url == null
                                    ? ProductVisual(
                                        name: widget.product.name,
                                        imageUrl: widget.product.boxImageUrl,
                                        kind: ProductVisual.parseKind(
                                          widget.product.kind,
                                        ),
                                        brandColor: widget.brandColor,
                                        height: 260,
                                      )
                                    : RxNetworkImage(
                                        imageUrl: entry.url!,
                                        fit: BoxFit.contain,
                                        width: double.infinity,
                                        height: double.infinity,
                                        fallbackIcon: LucideIcons.packageCheck,
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (widget.entries.length > 1)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < widget.entries.length; i++) ...[
                        if (i > 0) const SizedBox(width: 10),
                        InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () => _selectPage(i),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: i == _currentIndex
                                  ? colors.primary
                                  : colors.surface,
                              borderRadius: BorderRadius.circular(999),
                              boxShadow: i == _currentIndex
                                  ? null
                                  : [
                                      BoxShadow(
                                        color: colors.textPrimary.withValues(
                                          alpha: 0.06,
                                        ),
                                        blurRadius: 6,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                            ),
                            child: Text(
                              widget.entries[i].label,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: i == _currentIndex
                                    ? Colors.white
                                    : colors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

