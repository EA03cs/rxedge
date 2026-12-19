import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../app/l10n/l10n.dart';
import '../../../../app/theme/theme.dart';
import '../../../../core/widgets/product_visual.dart';
import '../../../learn/domain/entities/learning_entities.dart';
import '../../../learn/presentation/controllers/learn_controller.dart';
import '../../../learn/presentation/screens/learn_screen.dart';
import '../../../learn/presentation/screens/lesson_screen.dart';
import '../../../learn/presentation/screens/product_learning_screen.dart';
import '../../data/repositories/home_repository_impl.dart';
import '../../domain/entities/home_dashboard_entity.dart';
import 'home_material_opener.dart';
import 'home_photo.dart';
import 'home_targets.dart';

/// Continue Learning — the single full-width card at the top of Home.
///
/// It renders whatever the rep touched last: a lesson (with module progress) or
/// a material (with its file type and edition). When the backend has no
/// activity yet it falls back to the next uncompleted lesson, labelled "Next
/// up", and with nothing at all it offers the recommended product instead.
///
/// Opening an item records it (`/open`) so Home resumes the same item next time.
/// Lessons are rendered from the already-fetched list, so this call is the only
/// open event for a Home-initiated lesson.
class ContinueLearningCard extends ConsumerWidget {
  final ContinueLearningEntity? item;
  final RecommendedProductEntity? recommendedProduct;

  const ContinueLearningCard({
    super.key,
    this.item,
    this.recommendedProduct,
  });

  /// Public entry for callers that draw their own tile (the Home bento) but
  /// need the same open behaviour as tapping this card.
  void open(BuildContext context, WidgetRef ref) => _open(context, ref);

  void _open(BuildContext context, WidgetRef ref) {
    final it = item;
    if (it == null) {
      unawaited(_startRecommended(context, ref));
      return;
    }

    final repository = ref.read(homeRepositoryProvider);
    if (it.isMaterial) {
      unawaited(repository.recordMaterialOpen(it.id));
      unawaited(openHomeMaterial(
        context,
        id: it.id,
        title: it.itemTitle,
        fileUrl: it.fileUrl,
        thumbnailUrl: it.imageUrl,
        productName: it.productName,
        mimeType: it.mimeType,
        updatedAt: it.lastOpenedAt,
      ));
      return;
    }

    // LessonScreen records the open itself, so every route into a lesson is
    // covered by one call instead of one per entry point.
    unawaited(_openLesson(context, ref, it));
  }

  Future<void> _openLesson(
    BuildContext context,
    WidgetRef ref,
    ContinueLearningEntity it,
  ) async {
    final products = await loadHomeCatalogue(ref);
    if (!context.mounted) return;

    // Exact id match first: it survives a renamed product or lesson.
    for (final p in products) {
      for (final l in p.lessons) {
        if (l.id == it.id) {
          _push(context, LessonScreen(lesson: l));
          return;
        }
      }
    }

    ProductLearningEntity? matchedProduct;
    LessonEntity? matchedLesson;
    for (final p in products) {
      if (p.id == it.productId || p.name == it.productName) {
        matchedProduct = p;
        for (final l in p.lessons) {
          if (l.title == it.itemTitle) {
            matchedLesson = l;
            break;
          }
        }
        break;
      }
    }

    if (matchedLesson != null) {
      _push(context, LessonScreen(lesson: matchedLesson));
      return;
    }
    if (matchedProduct != null) {
      _push(context, ProductLearningScreen(product: matchedProduct));
      return;
    }
    _push(context, const LearnScreen());
  }

  Future<void> _startRecommended(BuildContext context, WidgetRef ref) async {
    final products = await loadHomeCatalogue(ref);
    if (!context.mounted) return;
    if (products.isEmpty) {
      _push(context, const LearnScreen());
      return;
    }
    final product = products.firstWhere(
      (p) =>
          p.id == recommendedProduct?.id ||
          p.name == recommendedProduct?.productName,
      orElse: () => products.first,
    );
    _push(context, ProductLearningScreen(product: product));
  }

  void _push(BuildContext context, Widget page) {
    Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(builder: (_) => page),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final it = item;
    final l10n = context.l10n;
    final colors = context.rxColors;

    final isMaterial = it?.isMaterial ?? false;
    final eyebrow = it == null
        ? null
        : (it.isLastOpened ? l10n.homeContinueFromLast : l10n.homeNextUp);
    final headline = it != null
        ? it.productName
        : (recommendedProduct != null
            ? l10n.homeStartWith(recommendedProduct!.productName)
            : l10n.homeStartLessonLabel);
    final subline = it != null
        ? it.itemTitle
        : (recommendedProduct?.therapeuticArea ?? '');
    final cta = it == null
        ? l10n.homeStartLessonLabel
        : (isMaterial ? l10n.homeOpenMaterial : l10n.homeContinueLabel);

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: RxSpacing.s16),
      child: Semantics(
        button: true,
        label: '$cta ${it?.itemTitle ?? headline}',
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(22.0),
          child: InkWell(
            onTap: () => _open(context, ref),
            borderRadius: BorderRadius.circular(22.0),
            child: Ink(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF003884),
                    Color(0xFF014E9E),
                    Color(0xFF023674),
                    Color(0xFF001F4D),
                  ],
                  stops: [0.0, 0.35, 0.70, 1.0],
                  begin: AlignmentDirectional.topStart,
                  end: AlignmentDirectional.bottomEnd,
                ),
                borderRadius: BorderRadius.circular(22.0),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF002456).withValues(alpha: 0.38),
                    blurRadius: 20.0,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22.0),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: HomePhoto(
                        url: it?.imageUrl,
                        asset: 'assets/images/2-home_continue.jpg',
                      ),
                    ),
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: AlignmentDirectional.topStart,
                            end: AlignmentDirectional.bottomEnd,
                            colors: [
                              const Color(0xFF002B63).withValues(alpha: 0.94),
                              const Color(0xFF003884).withValues(alpha: 0.82),
                              const Color(0xFF001B44).withValues(alpha: 0.92),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        20.0,
                        16.0,
                        20.0,
                        16.0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  eyebrow ?? l10n.homeContinueFromLast,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.72),
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ),
                              if (it != null && (it.pointsReward ?? 0) > 0)
                                _Chip(
                                  label: l10n.pointsPlusValue(it.pointsReward!),
                                  background: colors.accent.withValues(alpha: 0.18),
                                  foreground: colors.accentSoft,
                                ),
                            ],
                          ),
                          const SizedBox(height: RxSpacing.s8),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      headline,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: RxTypography.display(
                                        20,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      subline,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.white.withValues(alpha: 0.88),
                                        fontSize: 13,
                                        height: 1.3,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: RxSpacing.s12),
                              if (!isMaterial)
                                ProductVisual(
                                  name: it?.productName ??
                                      recommendedProduct?.productName ??
                                      '',
                                  imageUrl: it?.imageUrl ??
                                      recommendedProduct?.boxImageUrl,
                                  height: 74.0,
                                  rotation: 0.1,
                                )
                              else
                                Container(
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.14),
                                    borderRadius: RxRadii.borderBadge,
                                  ),
                                  child: const Icon(
                                    LucideIcons.fileText,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                ),
                            ],
                          ),
                          if (it != null && it.isLesson && it.totalModules > 0) ...[
                            const SizedBox(height: RxSpacing.s12),
                            Row(
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: RxRadii.borderPill,
                                    child: LinearProgressIndicator(
                                      value: it.progress.clamp(0.0, 1.0),
                                      minHeight: 5,
                                      backgroundColor:
                                          Colors.white.withValues(alpha: 0.22),
                                      valueColor: const AlwaysStoppedAnimation(
                                        Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: RxSpacing.s10),
                                Text(
                                  '${it.completedModules}/${it.totalModules}',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.9),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (it != null && isMaterial) ...[
                            const SizedBox(height: RxSpacing.s10),
                            Row(
                              children: [
                                _Chip(
                                  label: _materialLabel(context, it),
                                  background: Colors.white.withValues(alpha: 0.16),
                                  foreground: Colors.white,
                                ),
                                if (it.isNewEdition) ...[
                                  const SizedBox(width: RxSpacing.s6),
                                  _Chip(
                                    label: l10n.homeNewEdition,
                                    background: colors.accent,
                                    foreground: const Color(0xFF1B1200),
                                  ),
                                ],
                              ],
                            ),
                          ],
                          const SizedBox(height: RxSpacing.s14),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsetsDirectional.symmetric(
                                  horizontal: 14,
                                  vertical: 7,
                                ),
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: RxRadii.borderPill,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      isMaterial
                                          ? LucideIcons.externalLink
                                          : LucideIcons.play,
                                      size: 13,
                                      color: colors.primary,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      cta,
                                      style: TextStyle(
                                        color: colors.primary,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (it != null &&
                                  it.isLesson &&
                                  it.estimatedMinutes != null) ...[
                                const SizedBox(width: RxSpacing.s10),
                                Text(
                                  l10n.minutesCountLabel(it.estimatedMinutes!),
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.72),
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                              const Spacer(),
                              Container(
                                width: 30,
                                height: 30,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.16),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  context.chevronForward,
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ),
                            ],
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
      ),
    );
  }

  String _materialLabel(BuildContext context, ContinueLearningEntity it) {
    final raw = (it.materialType ?? it.mimeType ?? '').trim();
    if (raw.isEmpty) return context.l10n.homeMaterialLabel;
    final cleaned = raw.split('/').last.split('.').last;
    if (cleaned.isEmpty) return context.l10n.homeMaterialLabel;
    return cleaned[0].toUpperCase() + cleaned.substring(1);
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final Color background;
  final Color foreground;

  const _Chip({
    required this.label,
    required this.background,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: RxRadii.borderPill,
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: foreground,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
