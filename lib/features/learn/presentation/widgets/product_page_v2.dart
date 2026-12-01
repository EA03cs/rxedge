import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../app/theme/theme.dart';
import '../../../../core/utils/in_app_document_url.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../library/domain/entities/material_item_entity.dart';
import '../../../library/presentation/screens/pdf_viewer_screen.dart';
import '../../domain/entities/learning_entities.dart';

const _blue = Color(0xFF005CA8);
const _ink = Color(0xFF142433);
const _muted = Color(0xFF6B8196);
const _body = Color(0xFF2B3F52);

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
  final VoidCallback onLessons;

  const ProductPageV2({
    super.key,
    required this.product,
    required this.onLessons,
    this.initialSection = 0,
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
    if (_active != 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _jump(_active));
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
    if (best != _active) setState(() => _active = best);
  }

  int _lastVisibleSection() {
    for (var i = _keys.length - 1; i >= 0; i--) {
      if (_keys[i].currentContext != null) return i;
    }
    return 0;
  }

  Future<void> _jump(int i) async {
    setState(() => _active = i);
    final ctx = _keys[i].currentContext;
    if (ctx == null) return;
    await Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
      alignment: 0.0,
    );
    if (mounted) setState(() => _active = i);
  }

  String get _meta {
    final p = widget.product;
    final all = [
      ...p.positioning.keyMessaging,
      ...p.positioning.dosageHighlights,
    ].join(' ');
    final m = RegExp(r'(\d+)\s*mLs?', caseSensitive: false).firstMatch(all);
    final kind = (p.kind ?? '').trim();
    final base = kind.isNotEmpty ? kind : 'Eye drops';
    return m == null ? base : '$base \u00b7 ${m.group(1)} mL';
  }

  bool get _hasTearshield => [
    widget.product.productOverview ?? '',
    ...widget.product.positioning.keyMessaging,
  ].join(' ').toLowerCase().contains('tearshield');

  Future<void> _openStudy(SupportingStudyEntity s) async {
    final url = s.fileUrl.trim();
    if (!(url.startsWith('http://') || url.startsWith('https://'))) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This file is not available yet.'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }
    final material = MaterialItemEntity(
      id: 'study_${url.hashCode}',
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
      MaterialPageRoute(builder: (_) => PdfViewerScreen(material: material)),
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
                _hero(p),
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
                  studies.isEmpty ? null : _studies(studies),
                ),
                _card(
                  5,
                  'FAQ \u00b7 ${faqs.length} QUESTIONS',
                  faqs.isEmpty ? null : _faqs(faqs),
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
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: _ink.withValues(alpha: 0.08),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Icon(icon, size: 18, color: _ink),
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
            tooltip: 'Back',
          ),
          const Expanded(
            child: Text(
              'Product Navigator',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: _ink,
              ),
            ),
          ),
          _circle(
            LucideIcons.listOrdered,
            widget.onLessons,
            tooltip: 'Lessons',
          ),
        ],
      ),
    );
  }

  Widget _hero(ProductLearningEntity p) {
    final n = p.name.toLowerCase();
    final brand = n.contains('cool')
        ? const Color(0xFF0EA5E9)
        : n.contains('aqua')
        ? const Color(0xFF10B981)
        : _blue;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _cardDeco(),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 62,
            decoration: BoxDecoration(
              color: const Color(0xFFE9F1F8),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: ProductVisual(name: p.name, brandColor: brand, height: 50),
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
                  style: RxTypography.display(19, color: _ink),
                ),
                const SizedBox(height: 2),
                Text(
                  _meta,
                  style: const TextStyle(fontSize: 11.5, color: _muted),
                ),
                if (_hasTearshield) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE9F1F8),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'Tearshield\u2122 Technology',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF455C72),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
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
                color: on ? _blue : Colors.white,
                borderRadius: BorderRadius.circular(999),
                boxShadow: on
                    ? null
                    : [
                        BoxShadow(
                          color: _ink.withValues(alpha: 0.06),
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
                  color: on ? Colors.white : _body,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  BoxDecoration _cardDeco() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    boxShadow: [
      BoxShadow(
        color: _ink.withValues(alpha: 0.07),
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
              style: const TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: _muted,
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
      Text(t, style: const TextStyle(fontSize: 12, height: 1.45, color: _body));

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
                const Padding(
                  padding: EdgeInsets.only(top: 6, right: 8),
                  child: CircleAvatar(radius: 2.5, backgroundColor: _blue),
                ),
                Expanded(
                  child: Text(
                    t,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      color: _body,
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
    Widget tile(String? url, String label) => Expanded(
      child: Column(
        children: [
          Container(
            height: 64,
            decoration: BoxDecoration(
              color: const Color(0xFFE9F1F8),
              borderRadius: BorderRadius.circular(10),
            ),
            clipBehavior: Clip.antiAlias,
            alignment: Alignment.center,
            child: url == null
                ? ProductVisual(name: p.name, height: 56)
                : RxNetworkImage(
                    imageUrl: url,
                    height: 60,
                    fit: BoxFit.contain,
                    fallbackIcon: LucideIcons.packageCheck,
                  ),
          ),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: 9.5, color: _muted)),
        ],
      ),
    );
    final labels = ['Front', 'Back'];
    final count = shots.isEmpty ? 2 : shots.length.clamp(1, 2);
    return Row(
      children: [
        for (var i = 0; i < count; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          tile(shots.isEmpty ? null : shots[i].imageUrl, labels[i]),
        ],
      ],
    );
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
                        ? _blue
                        : const Color(0xFF52667A),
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
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _ink,
                        ),
                      ),
                      Text(
                        studies[i].studyType.contains('slide')
                            ? 'Slides'
                            : 'PDF',
                        style: const TextStyle(fontSize: 10, color: _muted),
                      ),
                    ],
                  ),
                ),
                if (studies[i].fileUrl.trim().isNotEmpty)
                  const Tooltip(
                    message: 'Open Study',
                    child: Icon(LucideIcons.download, size: 14, color: _muted),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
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
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _ink,
                        ),
                      ),
                    ),
                    Icon(
                      _openFaq == i
                          ? LucideIcons.chevronDown
                          : LucideIcons.chevronRight,
                      size: 14,
                      color: _muted,
                    ),
                  ],
                ),
                if (_openFaq == i) ...[
                  const SizedBox(height: 4),
                  Text(
                    faqs[i].answer,
                    style: const TextStyle(
                      fontSize: 11,
                      height: 1.4,
                      color: _muted,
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
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'They say: ${c.theirClaim}',
                  style: const TextStyle(fontSize: 11, color: _muted),
                ),
                const SizedBox(height: 2),
                Text(
                  c.howToRespond,
                  style: const TextStyle(
                    fontSize: 11.5,
                    height: 1.4,
                    color: _body,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
