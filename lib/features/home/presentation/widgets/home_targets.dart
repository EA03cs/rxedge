import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../challenges/presentation/screens/challenges_screen.dart';
import '../../../feedback/presentation/screens/feedback_screen.dart';
import '../../../learn/domain/entities/learning_entities.dart';
import '../../../learn/presentation/controllers/learn_controller.dart';
import '../../../learn/presentation/screens/learn_screen.dart';
import '../../../learn/presentation/screens/lesson_screen.dart';
import '../../../learn/presentation/screens/product_learning_screen.dart';
import '../../../library/presentation/screens/library_screen.dart';
import '../../domain/entities/home_dashboard_entity.dart';

/// What a dashboard banner, announcement or update should open.
enum HomeTargetType {
  product,
  lesson,
  material,
  challenge,
  quiz,
  feedback,
  library,
  learn,
  none,
}

/// Parses the dashboard `targetType` field. Unknown values fall back to `route`
/// so legacy banners keep behaving exactly as before.
HomeTargetType parseHomeTargetType(String? raw) {
  switch ((raw ?? '').trim().toLowerCase()) {
    case 'product':
      return HomeTargetType.product;
    case 'lesson':
      return HomeTargetType.lesson;
    case 'material':
      return HomeTargetType.material;
    case 'challenge':
      return HomeTargetType.challenge;
    case 'quiz':
      return HomeTargetType.quiz;
    case 'feedback':
      return HomeTargetType.feedback;
    case 'library':
      return HomeTargetType.library;
    case 'learn':
      return HomeTargetType.learn;
    case '':
      return HomeTargetType.none;
    default:
      return HomeTargetType.none;
  }
}

/// Legacy route matching, kept byte-for-byte in behaviour for banners that only
/// carry a `targetRoute` string.
HomeTargetType legacyRouteTarget(String? targetRoute) {
  final r = (targetRoute ?? '').toLowerCase();
  if (r.contains('product')) return HomeTargetType.product;
  if (r.contains('learn')) return HomeTargetType.learn;
  if (r.contains('library')) return HomeTargetType.library;
  if (r.contains('quiz')) return HomeTargetType.quiz;
  if (r.contains('challenge')) return HomeTargetType.challenge;
  if (r.contains('feedback') || r.contains('voice')) {
    return HomeTargetType.feedback;
  }
  return HomeTargetType.none;
}

Future<void> openBannerTarget(
  BuildContext context,
  WidgetRef ref,
  HomeBannerEntity banner,
) {
  final route = Uri.tryParse(banner.targetRoute?.trim() ?? '');
  final segments = route?.pathSegments ?? const <String>[];
  final productIndex = segments.indexWhere(
    (s) => ['product', 'products'].contains(s.toLowerCase()),
  );
  final productId = [
    banner.productId,
    route?.queryParameters['productId'],
    if (productIndex >= 0 && productIndex + 1 < segments.length)
      segments[productIndex + 1],
  ].whereType<String>().where((id) => id.trim().isNotEmpty).firstOrNull;
  final product =
      productId != null ||
      (banner.buttonLabel ?? '').toLowerCase().contains('open product') ||
      legacyRouteTarget(banner.targetRoute) == HomeTargetType.product;
  return openHomeTarget(
    context,
    ref,
    targetType:
        parseHomeTargetType(banner.targetType) == HomeTargetType.none && product
        ? 'product'
        : banner.targetType,
    targetId: (banner.targetId ?? '').trim().isNotEmpty
        ? banner.targetId
        : productId,
    targetRoute: banner.targetRoute,
    productName: banner.productName ?? banner.title,
  );
}

/// The learn catalogue, awaited once. Used by product/lesson targets so a tap
/// opens the product itself instead of the catalogue list. Never throws.
Future<List<ProductLearningEntity>> loadHomeCatalogue(WidgetRef ref) async {
  try {
    return await ref.read(learnControllerProvider.future);
  } catch (_) {
    return const <ProductLearningEntity>[];
  }
}

/// Resolves and opens a Home target.
///
/// Typed targets win; a banner with only `targetRoute` behaves as it did before
/// typed targets existed. Product and lesson targets need the learn catalogue;
/// when it cannot be loaded (offline, no assignment) the learn tab opens instead
/// of the tap doing nothing.
Future<void> openHomeTarget(
  BuildContext context,
  WidgetRef ref, {
  String? targetType,
  String? targetId,
  String? targetRoute,
  String? productName,
}) async {
  final typed = parseHomeTargetType(targetType);
  final type = typed == HomeTargetType.none
      ? legacyRouteTarget(targetRoute)
      : typed;

  final products =
      (type == HomeTargetType.product || type == HomeTargetType.lesson)
      ? await loadHomeCatalogue(ref)
      : const <ProductLearningEntity>[];
  if (!context.mounted) return;

  switch (type) {
    case HomeTargetType.product:
      final product =
          _productById(products, targetId) ??
          products
              .where(
                (p) =>
                    p.name.trim().toLowerCase() ==
                    productName?.trim().toLowerCase(),
              )
              .firstOrNull;
      _push(
        context,
        product != null
            ? ProductLearningScreen(product: product)
            : const LearnScreen(),
      );
    case HomeTargetType.lesson:
      final lesson = _lessonById(products, targetId);
      _push(
        context,
        lesson != null ? LessonScreen(lesson: lesson) : const LearnScreen(),
      );
    case HomeTargetType.material:
      _push(context, const LibraryScreen());
    case HomeTargetType.challenge:
      _push(context, const ChallengesScreen(initialTabIndex: 0));
    case HomeTargetType.quiz:
      _push(context, const ChallengesScreen(initialTabIndex: 1));
    case HomeTargetType.feedback:
      _push(context, const FeedbackScreen());
    case HomeTargetType.library:
      _push(context, const LibraryScreen());
    case HomeTargetType.learn:
      _push(context, const LearnScreen());
    case HomeTargetType.none:
      return;
  }
}

ProductLearningEntity? _productById(
  List<ProductLearningEntity> products,
  String? id,
) {
  final key = (id ?? '').trim();
  if (key.isEmpty) return null;
  for (final p in products) {
    if (p.id == key) return p;
  }
  return null;
}

LessonEntity? _lessonById(List<ProductLearningEntity> products, String? id) {
  final key = (id ?? '').trim();
  if (key.isEmpty) return null;
  for (final p in products) {
    for (final l in p.lessons) {
      if (l.id == key) return l;
    }
  }
  return null;
}

void _push(BuildContext context, Widget page) {
  Navigator.of(
    context,
    rootNavigator: true,
  ).push<void>(MaterialPageRoute(builder: (_) => page));
}
