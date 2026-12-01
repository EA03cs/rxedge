/// Domain Entities for RxEdge Home Dashboard
///
/// Follows Architecture Contract:
/// "Pure domain entities without JSON or Flutter dependencies."
enum MaterialBadgeType {
  newRelease,
  updated,
}

/// Active Continue Learning Item
class ContinueLearningEntity {
  final String id;
  final String productName;
  final String lessonTitle;
  final double progress; // 0.0 to 1.0
  final int totalModules;
  final int completedModules;
  final int? estimatedMinutes;

  const ContinueLearningEntity({
    required this.id,
    required this.productName,
    required this.lessonTitle,
    required this.progress,
    required this.totalModules,
    required this.completedModules,
    this.estimatedMinutes,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ContinueLearningEntity &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          productName == other.productName &&
          lessonTitle == other.lessonTitle &&
          progress == other.progress;

  @override
  int get hashCode =>
      id.hashCode ^ productName.hashCode ^ lessonTitle.hashCode ^ progress.hashCode;
}

/// Recommended Starting Product for new reps
class RecommendedProductEntity {
  final String id;
  final String productName;
  final String therapeuticArea;
  final String description;
  final String? boxImageUrl;

  const RecommendedProductEntity({
    required this.id,
    required this.productName,
    required this.therapeuticArea,
    required this.description,
    this.boxImageUrl,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecommendedProductEntity &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          productName == other.productName &&
          boxImageUrl == other.boxImageUrl;

  @override
  int get hashCode => id.hashCode ^ productName.hashCode ^ boxImageUrl.hashCode;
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
    this.scopeName = 'Company',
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

  const HomeBannerEntity({
    required this.imageUrl,
    this.title,
    this.targetRoute,
    this.subtitle,
    this.buttonLabel,
    this.placement,
  });

  bool get isCarousel => placement == 'carousel';

  @override
  bool operator ==(Object other) =>
      other is HomeBannerEntity &&
      imageUrl == other.imageUrl &&
      title == other.title &&
      targetRoute == other.targetRoute &&
      subtitle == other.subtitle &&
      buttonLabel == other.buttonLabel &&
      placement == other.placement;

  @override
  int get hashCode =>
      Object.hash(imageUrl, title, targetRoute, subtitle, buttonLabel, placement);
}

class HomeDashboardEntity {
  final ContinueLearningEntity? continueLesson;
  final RecommendedProductEntity? recommendedProduct;
  final MonthlyChallengeEntity challenge;
  final DoctorObjectionEntity objection;
  final List<MaterialUpdateEntity> recentMaterials;
  final RepStatsEntity stats;
  final int unreadNotificationCount;
  final List<HomeBannerEntity> banners;

  const HomeDashboardEntity({
    this.continueLesson,
    this.recommendedProduct,
    required this.challenge,
    required this.objection,
    required this.recentMaterials,
    required this.stats,
    this.unreadNotificationCount = 0,
    this.banners = const [],
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HomeDashboardEntity &&
          runtimeType == other.runtimeType &&
          continueLesson == other.continueLesson &&
          recommendedProduct == other.recommendedProduct &&
          challenge == other.challenge &&
          objection == other.objection &&
          stats == other.stats &&
          unreadNotificationCount == other.unreadNotificationCount;

  @override
  int get hashCode =>
      continueLesson.hashCode ^
      recommendedProduct.hashCode ^
      challenge.hashCode ^
      objection.hashCode ^
      stats.hashCode ^
      unreadNotificationCount.hashCode;
}
