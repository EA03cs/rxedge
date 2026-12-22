import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../learn/presentation/controllers/learn_controller.dart';
import '../../../learn/presentation/screens/lesson_screen.dart';
import '../../../learn/presentation/screens/product_learning_screen.dart';
import '../../../learn/presentation/widgets/product_page_v2.dart';
import '../../../library/presentation/controllers/library_controller.dart';
import '../../../library/presentation/screens/library_screen.dart';
import '../open_tracking.dart';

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
