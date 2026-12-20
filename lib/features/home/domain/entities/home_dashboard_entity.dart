/// Domain Entities for RxEdge Home Dashboard
///
/// Follows Architecture Contract:
/// "Pure domain entities without JSON or Flutter dependencies."
enum MaterialBadgeType {
  newRelease,
  updated,
}

/// What "Continue Learning" points at.
enum ContinueLearningType { lesson, material }

/// Where the Continue Learning item came from.
abstract final class ContinueLearningSource {
  /// The last lesson or material this rep actually opened.
  static const String lastOpened = 'last_opened';

  /// Fallback: the first uncompleted lesson by order.
  static const String nextIncomplete = 'next_incomplete';
}

/// Active Continue Learning Item.
///
/// A lesson and a material share this shape so the Home card can render either
/// one without branching on the whole widget tree. Material items carry
/// [fileUrl] / [mimeType] / [version] and leave the lesson progress at zero.
class ContinueLearningEntity {
  final String id;
  final String productName;
  final String lessonTitle;
  final double progress; // 0.0 to 1.0
  final int totalModules;
  final int completedModules;
  final int? estimatedMinutes;

  /// `lesson` or `material` (Home contract v2).
  final ContinueLearningType type;

  /// `last_opened` or `next_incomplete`.
  final String source;

  /// Material description, or the lesson summary.
  final String? description;

  /// Packshot / thumbnail supplied by the dashboard.
  final String? imageUrl;

  /// Materials only: the file the viewer opens.
  final String? fileUrl;
  final String? mimeType;
  final String? materialType;
  final int? version;
  final bool isNewEdition;
  final String? productId;
  final int? pointsReward;
  final bool isCompleted;
  final DateTime? lastOpenedAt;

  const ContinueLearningEntity({
    required this.id,
    required this.productName,
    required this.lessonTitle,
    required this.progress,
    required this.totalModules,
    required this.completedModules,
    this.estimatedMinutes,
    this.type = ContinueLearningType.lesson,
    this.source = ContinueLearningSource.nextIncomplete,
    this.description,
    this.imageUrl,
    this.fileUrl,
    this.mimeType,
    this.materialType,
    this.version,
    this.isNewEdition = false,
    this.productId,
    this.pointsReward,
    this.isCompleted = false,
    this.lastOpenedAt,
  });

  bool get isLesson => type == ContinueLearningType.lesson;
  bool get isMaterial => type == ContinueLearningType.material;

  /// True when this is what the rep actually opened last, false for the
  /// "next uncompleted lesson" fallback.
  bool get isLastOpened => source == ContinueLearningSource.lastOpened;

  /// Title of the item itself (lesson or material).
  String get itemTitle => lessonTitle;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ContinueLearningEntity &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          type == other.type &&
          source == other.source &&
          productName == other.productName &&
          lessonTitle == other.lessonTitle &&
          progress == other.progress;

  @override
  int get hashCode =>
      id.hashCode ^
      type.hashCode ^
      source.hashCode ^
      productName.hashCode ^
      lessonTitle.hashCode ^
      progress.hashCode;
}

/// Recommended Starting Product for new reps
class RecommendedProductEntity {
  final String id;
  final String productName;
  final String therapeuticArea;
  final String description;
  final String? boxImageUrl;

  /// The short product clip (5-10 seconds) when the dashboard set one. Null
  /// means no clip, and the card shows no play affordance.
  final String? videoUrl;

  const RecommendedProductEntity({
    required this.id,
    required this.productName,
    required this.therapeuticArea,
    required this.description,
    this.boxImageUrl,
    this.videoUrl,
  });

  bool get hasVideo => (videoUrl ?? '').trim().isNotEmpty;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecommendedProductEntity &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          productName == other.productName &&
          boxImageUrl == other.boxImageUrl &&
          videoUrl == other.videoUrl;

  @override
  int get hashCode =>
      id.hashCode ^ productName.hashCode ^ boxImageUrl.hashCode ^ videoUrl.hashCode;
}

/// Active Monthly Challenge Card Data
class MonthlyChallengeEntity {
  final String id;
  final String title;
  final int daysLeft;
  final double progress; // 0.0 to 1.0
  final int currentRank;
  final int totalParticipants;
  final String scopeName;
  final String? imageUrl;

  const MonthlyChallengeEntity({
    required this.id,
    required this.title,
    required this.daysLeft,
    required this.progress,
    required this.currentRank,
    required this.totalParticipants,
    this.scopeName = '',
    this.imageUrl,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MonthlyChallengeEntity &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          title == other.title &&
          currentRank == other.currentRank &&
          scopeName == other.scopeName;

  @override
  int get hashCode =>
      id.hashCode ^ title.hashCode ^ currentRank.hashCode ^ scopeName.hashCode;
}

/// Objection of the Month Quote Data
class DoctorObjectionEntity {
  final String id;
  final String doctorQuote;
  final String doctorName;
  final String specialty;
  final String productConcerned;
  final String responseSummary;

  const DoctorObjectionEntity({
    required this.id,
    required this.doctorQuote,
    required this.doctorName,
    required this.specialty,
    required this.productConcerned,
    required this.responseSummary,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DoctorObjectionEntity &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          doctorQuote == other.doctorQuote;

  @override
  int get hashCode => id.hashCode ^ doctorQuote.hashCode;
}

/// Recent Library Material Item for "What's new"
class MaterialUpdateEntity {
  final String id;
  final String title;
  final String specialty;
  final MaterialBadgeType badgeType;
  final DateTime updatedAt;
  final String? thumbnailUrl;
  final String? fileUrl;

  const MaterialUpdateEntity({
    required this.id,
    required this.title,
    required this.specialty,
    required this.badgeType,
    required this.updatedAt,
    this.thumbnailUrl,
    this.fileUrl,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MaterialUpdateEntity &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          title == other.title;

  @override
  int get hashCode => id.hashCode ^ title.hashCode;
}

/// One row of Home "Latest updates": a new or re-issued material, or a
/// dashboard announcement banner.
enum HomeUpdateKind { material, announcement }

class HomeUpdateEntity {
  final HomeUpdateKind kind;
  final String id;
  final String title;
  final String? subtitle;
  final String? imageUrl;

  /// Material re-issued as a new version.
  final bool isNewEdition;

  /// When the update happened (material version date, banner publish date).
  final DateTime? occurredAt;

  final String? fileUrl;
  final String? mimeType;
  final String? materialType;
  final int? version;
  final String? productName;

  /// Announcement banners keep their own target.
  final String? targetType;
  final String? targetId;
  final String? targetRoute;

  const HomeUpdateEntity({
    required this.kind,
    required this.id,
    required this.title,
    this.subtitle,
    this.imageUrl,
    this.isNewEdition = false,
    this.occurredAt,
    this.fileUrl,
    this.mimeType,
    this.materialType,
    this.version,
    this.productName,
    this.targetType,
    this.targetId,
    this.targetRoute,
  });

  bool get isMaterial => kind == HomeUpdateKind.material;
  bool get isAnnouncement => kind == HomeUpdateKind.announcement;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HomeUpdateEntity &&
          kind == other.kind &&
          id == other.id &&
          title == other.title;

  @override
  int get hashCode => kind.hashCode ^ id.hashCode ^ title.hashCode;
}

/// A quiz the rep can still take.
enum QuizAvailability { open, upcoming }

class UpcomingQuizEntity {
  final String id;
  final String title;
  final QuizAvailability status;
  final DateTime? startDate;
  final DateTime? endDate;
  final int questionsCount;
  final int challengeMarksReward;
  final String? imageUrl;
  final String? productName;
  final String? lessonTitle;

  const UpcomingQuizEntity({
    required this.id,
    required this.title,
    this.status = QuizAvailability.open,
    this.startDate,
    this.endDate,
    this.questionsCount = 0,
    this.challengeMarksReward = 0,
    this.imageUrl,
    this.productName,
    this.lessonTitle,
  });

  bool get isOpen => status == QuizAvailability.open;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UpcomingQuizEntity && id == other.id && title == other.title;

  @override
  int get hashCode => id.hashCode ^ title.hashCode;
}

/// The next challenge whose start date is still in the future.
class UpcomingChallengeEntity {
  final String id;
  final String title;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? imageUrl;
  final String? description;

  const UpcomingChallengeEntity({
    required this.id,
    required this.title,
    this.startDate,
    this.endDate,
    this.imageUrl,
    this.description,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UpcomingChallengeEntity && id == other.id && title == other.title;

  @override
  int get hashCode => id.hashCode ^ title.hashCode;
}

class QuarterlyBadgeSummaryEntity {
  final String id;
  final String title;
  final String description;
  final String? achievementCriteria;
  final int? quarter;
  final int? year;

  const QuarterlyBadgeSummaryEntity({
    required this.id,
    required this.title,
    this.description = '',
    this.achievementCriteria,
    this.quarter,
    this.year,
  });
}

class RepStatsEntity {
  final int points;
  final int streakDays;
  final int quizzesCompleted;
  final int creditsEarned;
  final int monthlySubmissions;
  final int completedLessons;
  final int totalLessons;
  final List<QuarterlyBadgeSummaryEntity> quarterlyBadges;

  const RepStatsEntity({
    required this.points,
    required this.streakDays,
    required this.quizzesCompleted,
    this.creditsEarned = 0,
    this.monthlySubmissions = 0,
    this.completedLessons = 0,
    this.totalLessons = 0,
    this.quarterlyBadges = const [],
  });

  int get challengeMarks => creditsEarned > 0 ? creditsEarned : points;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RepStatsEntity &&
          runtimeType == other.runtimeType &&
          points == other.points &&
          streakDays == other.streakDays &&
          quizzesCompleted == other.quizzesCompleted &&
          creditsEarned == other.creditsEarned &&
          monthlySubmissions == other.monthlySubmissions;

  @override
  int get hashCode =>
      points.hashCode ^
      streakDays.hashCode ^
      quizzesCompleted.hashCode ^
      creditsEarned.hashCode ^
      monthlySubmissions.hashCode;
}

/// Aggregated Home Dashboard Entity
/// Dashboard-managed banner shown in the Home hero.
class HomeBannerEntity {
  final String imageUrl;
  final String? title;
  final String? targetRoute;
  final String? subtitle;
  final String? buttonLabel;

  /// `carousel` -> shown in the Home banner carousel. Anything else (or null)
  /// -> used as a photo slot (header / tiles) by order.
  final String? placement;

  /// Typed target from the dashboard: `product`, `route`, `challenge`, `quiz`,
  /// `material`, or null for legacy banners that only carry [targetRoute].
  final String? targetType;
  final String? targetId;

  /// Resolved product summary when [targetType] is `product`.
  final String? productName;
  final String? productBoxImageUrl;

  /// Id of the product this banner opens, when the dashboard resolved one.
  final String? productId;

  /// The product's short clip, so a spotlight banner can play it in place.
  final String? productVideoUrl;

  const HomeBannerEntity({
    required this.imageUrl,
    this.title,
    this.targetRoute,
    this.subtitle,
    this.buttonLabel,
    this.placement,
    this.targetType,
    this.targetId,
    this.productName,
    this.productBoxImageUrl,
    this.productId,
    this.productVideoUrl,
  });

  bool get isCarousel => placement == 'carousel';

  /// A spotlight banner replaces the computed product spotlight on Home.
  bool get isSpotlight => placement == 'spotlight';

  bool get hasVideo => (productVideoUrl ?? '').trim().isNotEmpty;

  bool get hasTypedTarget =>
      (targetType ?? '').trim().isNotEmpty && (targetId ?? '').trim().isNotEmpty;

  @override
  bool operator ==(Object other) =>
      other is HomeBannerEntity &&
      imageUrl == other.imageUrl &&
      title == other.title &&
      targetRoute == other.targetRoute &&
      subtitle == other.subtitle &&
      buttonLabel == other.buttonLabel &&
      placement == other.placement &&
      targetType == other.targetType &&
      targetId == other.targetId;

  @override
  int get hashCode => Object.hash(imageUrl, title, targetRoute, subtitle,
      buttonLabel, placement, targetType, targetId);
}

/// One Home section as the dashboard ordered it.
class HomeSectionEntity {
  final String key;
  final bool visible;
  final int order;

  const HomeSectionEntity({
    required this.key,
    this.visible = true,
    this.order = 0,
  });

  @override
  bool operator ==(Object other) =>
      other is HomeSectionEntity &&
      key == other.key &&
      visible == other.visible &&
      order == other.order;

  @override
  int get hashCode => Object.hash(key, visible, order);
}

class HomeDashboardEntity {
  final ContinueLearningEntity? continueLesson;

  /// Home contract v2: the last item the rep opened, or the next uncompleted
  /// lesson. Falls back to [continueLesson] when the backend is older.
  final ContinueLearningEntity? continueLearning;

  final RecommendedProductEntity? recommendedProduct;

  /// The newest products the rep can see, newest first. Empty when the
  /// backend sends nothing, in which case Home hides the shelf.
  final List<RecommendedProductEntity> latestProducts;

  final MonthlyChallengeEntity challenge;
  final DoctorObjectionEntity objection;
  final List<MaterialUpdateEntity> recentMaterials;

  /// New or re-issued materials plus announcements, newest first.
  final List<HomeUpdateEntity> latestUpdates;

  /// Quizzes the rep can still take (open first, then upcoming).
  final List<UpcomingQuizEntity> upcomingQuizzes;
  final UpcomingChallengeEntity? upcomingChallenge;

  final RepStatsEntity stats;
  final int unreadNotificationCount;
  final List<HomeBannerEntity> banners;

  /// Admin-picked Home spotlight banners, in dashboard order. When this is not
  /// empty the product spotlight section renders these instead of the card
  /// computed from the newest active product.
  final List<HomeBannerEntity> spotlightBanners;

  /// Admin-controlled order and visibility of the Home sections. Empty means
  /// the backend sent nothing, and Home keeps its built-in order.
  final List<HomeSectionEntity> homeSections;

  const HomeDashboardEntity({
    this.continueLesson,
    this.continueLearning,
    this.recommendedProduct,
    this.latestProducts = const [],
    required this.challenge,
    required this.objection,
    required this.recentMaterials,
    this.latestUpdates = const [],
    this.upcomingQuizzes = const [],
    this.upcomingChallenge,
    required this.stats,
    this.unreadNotificationCount = 0,
    this.banners = const [],
    this.spotlightBanners = const [],
    this.homeSections = const [],
  });

  /// True when the dashboard wants [key] on Home. An unknown key is treated as
  /// visible, so a section the app renders but the backend has never heard of
  /// keeps showing.
  bool sectionVisible(String key) {
    for (final section in homeSections) {
      if (section.key == key) return section.visible;
    }
    return true;
  }

  /// The section keys in the order the dashboard set, defaulting to [fallback]
  /// for anything the layout did not mention.
  List<String> orderedSections(List<String> fallback) {
    if (homeSections.isEmpty) return fallback;
    final known = <String>[];
    for (final section in homeSections) {
      if (section.visible && !known.contains(section.key)) known.add(section.key);
    }
    for (final key in fallback) {
      if (!homeSections.any((s) => s.key == key)) known.add(key);
    }
    return known;
  }

  /// What the Continue Learning card renders: the new field when the backend
  /// sends it, otherwise the legacy lesson field.
  ContinueLearningEntity? get resumeItem => continueLearning ?? continueLesson;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HomeDashboardEntity &&
          runtimeType == other.runtimeType &&
          continueLesson == other.continueLesson &&
          continueLearning == other.continueLearning &&
          recommendedProduct == other.recommendedProduct &&
          challenge == other.challenge &&
          objection == other.objection &&
          stats == other.stats &&
          unreadNotificationCount == other.unreadNotificationCount;

  @override
  int get hashCode =>
      continueLesson.hashCode ^
      continueLearning.hashCode ^
      recommendedProduct.hashCode ^
      challenge.hashCode ^
      objection.hashCode ^
      stats.hashCode ^
      unreadNotificationCount.hashCode;
}
