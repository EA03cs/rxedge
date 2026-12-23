import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../learn/presentation/controllers/learn_controller.dart';
import '../../../learn/presentation/screens/lesson_screen.dart';
import '../../../learn/presentation/screens/product_learning_screen.dart';
import '../../../learn/presentation/widgets/product_page_v2.dart';
import '../../../library/presentation/controllers/library_controller.dart';
import '../../../library/presentation/screens/library_screen.dart';
import '../open_tracking.dart';
import '../../../../core/network/url_resolver.dart';
import '../../../../core/utils/in_app_document_url.dart';
import '../../../library/domain/entities/material_item_entity.dart';
import '../../../library/presentation/screens/pdf_viewer_screen.dart';

typedef LearningTarget = ({
  String title,
  String subtitle,
  String? image,
  void Function(BuildContext, WidgetRef) open,
});

// Resolve saved IDs against the current catalogue so removed items and stale
// file links never become permanent shortcuts.
final learningTargetProvider = Provider<LearningTarget?>((ref) {
  final last = ref.watch(learningLocationProvider);
  if (last == null) return null;
  if (last.kind == 'material') {
    final materials = ref
        .watch(libraryControllerProvider)
        .valueOrNull
        ?.allMaterials;
    final item = materials?.where((m) => m.id == last.id).firstOrNull;
    if (item == null || (!item.hasFileUrl && item.slides.isEmpty)) return null;
    return (
      title: item.title,
      subtitle: item.productName,
      image: item.thumbnailUrl,
      open: (context, ref) => LibraryScreen.openViewer(context, ref, item),
    );
  }

  void push(BuildContext context, Widget page) {
    Navigator.of(
      context,
      rootNavigator: true,
    ).push<void>(MaterialPageRoute(builder: (_) => page));
  }

  final products = ref.watch(learnControllerProvider).valueOrNull;
  if (products == null) return null;
  for (final product in products) {
    if (last.kind == 'study' && last.id.startsWith('${product.id}:')) {
      final detail =
          ref.watch(productRemoteDetailProvider(product.id)).valueOrNull ??
          product;
      final study = detail.supportingStudies
          .where((s) => '${product.id}:${s.id}' == last.id)
          .firstOrNull;
      if (study == null) return null;
      final url = UrlResolver.resolve(study.fileUrl);
      if (url == null ||
          !(url.startsWith('https://') || url.startsWith('http://'))) {
        return null;
      }
      return (
        title: study.title,
        subtitle: product.name,
        image: product.boxImageUrl,
        open: (context, ref) => push(
          context,
          PdfViewerScreen(
            studyProductId: product.id,
            material: MaterialItemEntity(
              id: study.id,
              title: study.title,
              productName: product.name,
              category: MaterialCategory.edetail,
              fileType: MaterialFileType.pdf,
              fileSizeBytes: 0,
              updatedAt: DateTime.now(),
              description: study.title,
              fileUrl: InAppDocumentUrl.toDirect(url),
            ),
          ),
        ),
      );
    }
    if (last.kind == 'product' && product.id == last.id) {
      final index = last.section.clamp(0, productPageSections.length - 1);
      return (
        title: product.name,
        subtitle: productPageSections[index],
        image: product.boxImageUrl,
        open: (context, ref) => push(
          context,
          ProductLearningScreen(product: product, initialTab: index),
        ),
      );
    }
    if (last.kind == 'lesson') {
      for (final lesson in product.lessons) {
        if (lesson.id == last.id) {
          return (
            title: lesson.title,
            subtitle: product.name,
            image: product.boxImageUrl,
            open: (context, ref) => push(context, LessonScreen(lesson: lesson)),
          );
        }
      }
    }
  }
  return null;
});
