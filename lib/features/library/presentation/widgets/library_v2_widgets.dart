import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../app/l10n/l10n.dart';
import '../../../../app/theme/theme.dart';
import '../../domain/entities/material_item_entity.dart';

/// v2 Clear Sight building blocks for the Marketing Hub (Library) page.
const Color kLibInk = Color(0xFF12263D);
const Color kLibMuted = Color(0xFF52677D);
const Color kLibLabel = Color(0xFF8499AE);
const Color kLibBlue = Color(0xFF005CA8);
const Color kLibAction = Color(0xFF1F7FD0);
const Color kLibTeal = Color(0xFF2FB8D0);
const Color kLibPillOff = Color(0xFFEAF2F8);

class LibraryV2SectionLabel extends StatelessWidget {
  final String text;
  const LibraryV2SectionLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.rxColors;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(20.0, 8.0, 20.0, 8.0),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.9,
          color: colors.textTertiary,
        ),
      ),
    );
  }
}

class LibraryV2ProductPills extends StatelessWidget {
  final String? selectedProduct;
  final List<String> products;
  final ValueChanged<String> onSelected;
  const LibraryV2ProductPills({
    super.key,
    required this.selectedProduct,
    required this.products,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.rxColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pillBg = isDark ? colors.surfaceMuted : kLibPillOff;
    // Product names come from the materials returned by the server.
    final names = products;
    final sel = selectedProduct ?? (names.isEmpty ? '' : names.first);
    if (names.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 20.0),
      child: Wrap(
        spacing: 8.0,
        runSpacing: 8.0,
        children: [
          for (final n in names)
            GestureDetector(
              onTap: () => onSelected(n),
              child: Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 12.0,
                  vertical: 6.0,
                ),
                decoration: BoxDecoration(
                  color: sel == n ? colors.primary : pillBg,
                  borderRadius: BorderRadius.circular(999.0),
                ),
                child: Text(
                  n,
                  style: TextStyle(
                    fontSize: 11.0,
                    fontWeight: sel == n ? FontWeight.w700 : FontWeight.w600,
                    color: sel == n ? Colors.white : colors.textSecondary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class LibraryV2MaterialRow extends StatelessWidget {
  final MaterialItemEntity item;
  final VoidCallback onTap;
  const LibraryV2MaterialRow({super.key, required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.rxColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final soonBg = isDark ? colors.surfaceMuted : const Color(0xFFE5EEF4);
    final available = item.fileUrl?.trim().isNotEmpty ?? false;
    final isSlides = item.fileType == MaterialFileType.edetailSlides;
    final tint = isSlides ? kLibTeal : kLibAction;
    final l10n = context.l10n;
    final subtitle = switch (item.fileType) {
      MaterialFileType.pdf => 'PDF',
      MaterialFileType.image => l10n.libraryV2TypeImage,
      MaterialFileType.edetailSlides => l10n.libraryV2TypeSupportingStudies,
    };
    final color = available ? tint : const Color(0xFF8A9AAB);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16.0, 0, 16.0, 10.0),
      child: Material(
        color: colors.surface.withValues(alpha: available ? 1.0 : 0.7),
        borderRadius: BorderRadius.circular(14.0),
        child: InkWell(
          borderRadius: BorderRadius.circular(14.0),
          onTap: available ? onTap : null,
          child: Padding(
            padding: const EdgeInsetsDirectional.all(10.0),
            child: Row(
              children: [
                Container(
                  width: 32.0,
                  height: 32.0,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(9.0),
                  ),
                  child: Icon(
                    isSlides ? LucideIcons.presentation : LucideIcons.fileText,
                    size: 16.0,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 10.0),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.0,
                          fontWeight: FontWeight.w700,
                          color: isDark ? colors.textPrimary : kLibInk,
                        ),
                      ),
                      const SizedBox(height: 1.0),
                      Text(
                        available ? subtitle : l10n.libraryV2NotAvailableYet,
                        style: TextStyle(
                          fontSize: 10.5,
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (available)
                  Container(
                    width: 26.0,
                    height: 26.0,
                    decoration: BoxDecoration(
                      color: kLibAction,
                      borderRadius: BorderRadius.circular(8.0),
                    ),
                    child: Icon(
                      Directionality.of(context) == TextDirection.rtl
                          ? LucideIcons.chevronLeft
                          : LucideIcons.chevronRight,
                      size: 14.0,
                      color: Colors.white,
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 8.0,
                      vertical: 3.0,
                    ),
                    decoration: BoxDecoration(
                      color: soonBg,
                      borderRadius: BorderRadius.circular(999.0),
                    ),
                    child: Text(
                      l10n.libraryV2Soon,
                      style: TextStyle(
                        fontSize: 10.0,
                        fontWeight: FontWeight.w700,
                        color: colors.textSecondary,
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

class LibraryV2EmptyCard extends StatelessWidget {
  final String message;
  const LibraryV2EmptyCard(this.message, {super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.rxColors;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16.0, 0, 16.0, 10.0),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsetsDirectional.symmetric(vertical: 12.0),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(14.0),
        ),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: colors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class LibraryV2FooterNote extends StatelessWidget {
  final DateTime? lastUpdate;
  const LibraryV2FooterNote({super.key, this.lastUpdate});

  @override
  Widget build(BuildContext context) {
    final colors = context.rxColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pillBg = isDark ? colors.surfaceMuted : kLibPillOff;
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toString();
    final text = lastUpdate == null
        ? l10n.libraryV2FooterNote
        : l10n.libraryV2FooterNoteWithDate(
            DateFormat.MMMM(locale).format(lastUpdate!),
          );
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16.0, 6.0, 16.0, 24.0),
      child: Container(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 12.0,
          vertical: 10.0,
        ),
        decoration: BoxDecoration(
          color: pillBg.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(14.0),
        ),
        child: Row(
          children: [
            const Icon(LucideIcons.clock, size: 12.0, color: kLibAction),
            const SizedBox(width: 8.0),
            Expanded(
              child: Text(
                text,
                style: TextStyle(fontSize: 10.0, color: colors.textSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
