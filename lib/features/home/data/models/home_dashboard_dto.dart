import 'dart:math' as math;
import '../../domain/entities/home_dashboard_entity.dart';

/// DTOs for RxEdge Home Dashboard
/// Supports both the backend `GET /dashboard/home` JSON shape (camelCase) and
/// cached/test snake_case maps seamlessly.
class HomeDashboardDto {
  final ContinueLearningDto? continueLesson;

  /// Home contract v2: last opened lesson/material, or next uncompleted lesson.
  final ContinueLearningDto? continueLearning;

  final RecommendedProductDto? recommendedProduct;
  final MonthlyChallengeDto challenge;
  final DoctorObjectionDto objection;
  final List<MaterialUpdateDto> recentMaterials;
  final List<HomeUpdateDto> latestUpdates;
  final List<UpcomingQuizDto> upcomingQuizzes;
  final UpcomingChallengeDto? upcomingChallenge;
  final RepStatsDto stats;
  final int unreadNotificationCount;
  final List<HomeBannerEntity> banners;

  const HomeDashboardDto({
    this.continueLesson,
    this.continueLearning,
    this.recommendedProduct,
    required this.challenge,
    required this.objection,
    required this.recentMaterials,
    this.latestUpdates = const [],
    this.upcomingQuizzes = const [],
    this.upcomingChallenge,
    required this.stats,
    this.unreadNotificationCount = 0,
    this.banners = const [],
  });

  /// Null-safe: absent/invalid `homeBanners` (backend not migrated) -> [].
  static List<HomeBannerEntity> parseBanners(Object? raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map<dynamic, dynamic>>()
        .map((m) {
          final product = m['product'] is Map
              ? Map<String, dynamic>.from(m['product'] as Map)
              : const <String, dynamic>{};
          return HomeBannerEntity(
            imageUrl: (m['imageUrl'] ?? m['image_url'] ?? '').toString(),
            title: m['title']?.toString(),
            targetRoute: (m['targetRoute'] ?? m['target_route'])?.toString(),
            subtitle: m['subtitle']?.toString(),
            buttonLabel: (m['buttonLabel'] ?? m['button_label'])?.toString(),
            placement: m['placement']?.toString(),
            targetType: (m['targetType'] ?? m['target_type'])?.toString(),
            targetId: (m['targetId'] ?? m['target_id'])?.toString(),
            productName: (product['name'] ?? m['productName'])?.toString(),
            productBoxImageUrl: (product['boxImageUrl'] ??
                    m['productBoxImageUrl'] ??
                    m['boxImageUrl'])
                ?.toString(),
          );
        })
        .where((b) => b.imageUrl.isNotEmpty)
        .toList();
  }

  factory HomeDashboardDto.fromJson(Map<String, dynamic> json) {
    final bool isBackendPayload = json.containsKey('challengeMarks') ||
        json.containsKey('creditsEarned') ||
        json.containsKey('userPoints') ||
        json.containsKey('continueLearningLesson') ||
        json.containsKey('continueLearning') ||
        json.containsKey('recommendedProduct') ||
        json.containsKey('monthlyChallenge') ||
        json.containsKey('objectionOfTheMonth');

    if (isBackendPayload) {
      return HomeDashboardDto._fromBackendJson(json);
    }

    final rawMaterials = json['recent_materials'] as List<dynamic>? ?? [];
    final continueLesson = json['continue_lesson'] is Map
        ? ContinueLearningDto.fromJson(
            Map<String, dynamic>.from(json['continue_lesson'] as Map),
          )
        : null;
    final continueLearning = json['continue_learning'] is Map
        ? ContinueLearningDto.fromJson(
            Map<String, dynamic>.from(json['continue_learning'] as Map),
          )
        : null;
    final recommendedProduct = json['recommended_product'] is Map
        ? RecommendedProductDto.fromJson(
            Map<String, dynamic>.from(json['recommended_product'] as Map),
          )
        : null;
    final challenge = MonthlyChallengeDto.fromJson(
      Map<String, dynamic>.from(json['challenge'] as Map? ?? const {}),
    );
    final objection = DoctorObjectionDto.fromJson(
      Map<String, dynamic>.from(json['objection'] as Map? ?? const {}),
    );

    return HomeDashboardDto(
      continueLesson: continueLesson,
      continueLearning: continueLearning,
      recommendedProduct: recommendedProduct,
      challenge: challenge,
      objection: objection,
      recentMaterials: rawMaterials
          .whereType<Map<dynamic, dynamic>>()
          .map((e) => MaterialUpdateDto.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      latestUpdates: HomeUpdateDto.listFromJson(json['latest_updates']),
      upcomingQuizzes: UpcomingQuizDto.listFromJson(json['upcoming_quizzes']),
      upcomingChallenge: UpcomingChallengeDto.tryFromJson(
        json['upcoming_challenge'],
      ),
      stats: RepStatsDto.fromJson(
        Map<String, dynamic>.from(json['stats'] as Map? ?? const {}),
      ),
      unreadNotificationCount:
          (json['unread_notification_count'] as num?)?.toInt() ?? 0,
      banners: parseBanners(json['banners']),
    );
  }

  factory HomeDashboardDto._fromBackendJson(Map<String, dynamic> json) {
    final rawLesson = json['continueLearningLesson'];
    final rawProgress = json['lessonProgress'];
    final rawIndividual = json['individualProgress'];
    final progressSource = rawProgress is Map
        ? rawProgress
        : (rawIndividual is Map ? rawIndividual : null);
    ContinueLearningDto? continueLesson;
    if (rawLesson is Map) {
      final lessonMap = Map<String, dynamic>.from(rawLesson);
      if (progressSource is Map) {
        lessonMap['completed_modules'] = progressSource['completedCount'] ??
            progressSource['completedLessons'] ??
            0;
        lessonMap['total_modules'] =
            progressSource['totalCount'] ?? progressSource['totalLessons'] ?? 0;
      }
      continueLesson = ContinueLearningDto.fromJson(lessonMap);
    }

    // Home contract v2. When the backend sends the new field, it is the source
    // of truth for Continue Learning; the legacy field above stays untouched
    // for older clients and for the widget fallback.
    ContinueLearningDto? continueLearning;
    final rawContinue = json['continueLearning'];
    if (rawContinue is Map) {
      continueLearning = ContinueLearningDto.fromJson(
        Map<String, dynamic>.from(rawContinue),
      );
    } else if (continueLesson != null) {
      continueLearning = continueLesson;
    }

    final rawProduct = json['recommendedProduct'];
    final rawChallenge = json['monthlyChallenge'];
    final rawObjection = json['objectionOfTheMonth'];
    final rawMaterials = json['recentClinicalMaterials'] as List<dynamic>? ?? [];

    RecommendedProductDto? resolvedProduct;
    if (rawProduct is Map) {
      resolvedProduct = RecommendedProductDto.fromJson(Map<String, dynamic>.from(rawProduct));
    }
    MonthlyChallengeDto resolvedChallenge;
    final challengeMap = rawChallenge is Map
        ? Map<String, dynamic>.from(rawChallenge)
        : <String, dynamic>{};
    if (json['currentChallengeRank'] != null) {
      challengeMap['current_rank'] = json['currentChallengeRank'];
    }
    if (challengeMap['scopeName'] == null &&
        challengeMap['scope_name'] == null &&
        json['scopeName'] != null) {
      challengeMap['scopeName'] = json['scopeName'];
    }
    if (rawChallenge is Map) {
      resolvedChallenge = MonthlyChallengeDto.fromJson(challengeMap);
    } else {
      resolvedChallenge = const MonthlyChallengeDto(
        id: '',
        title: '',
        daysLeft: 0,
        progress: 0.0,
        currentRank: 0,
        totalParticipants: 0,
      );
    }

    DoctorObjectionDto resolvedObjection;
    if (rawObjection is Map) {
      resolvedObjection = DoctorObjectionDto.fromJson(Map<String, dynamic>.from(rawObjection));
    } else {
      resolvedObjection = const DoctorObjectionDto(
        id: '',
        doctorQuote: '',
        doctorName: '',
        specialty: '',
        productConcerned: '',
        responseSummary: '',
      );
    }

    final List<MaterialUpdateDto> finalMaterials = rawMaterials
        .whereType<Map<dynamic, dynamic>>()
        .map((e) => MaterialUpdateDto.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    final individualProgress = json['individualProgress'] is Map
        ? Map<String, dynamic>.from(json['individualProgress'] as Map)
        : null;
    final lessonProgressMap = rawProgress is Map
        ? Map<String, dynamic>.from(rawProgress)
        : null;
    final rawBadges = (json['quarterlyBadges'] ?? json['achievements']) as List<dynamic>? ??
        const <dynamic>[];
    final parsedBadges = rawBadges
        .whereType<Map<dynamic, dynamic>>()
        .map((raw) {
          final bMap = Map<String, dynamic>.from(raw);
          final nested = bMap['badge'] is Map
              ? Map<String, dynamic>.from(bMap['badge'] as Map)
              : bMap;
          return QuarterlyBadgeSummaryEntity(
            id: (bMap['badgeId'] ?? nested['id'] ?? bMap['id'])?.toString() ?? '',
            title: (nested['title'] ?? nested['name'] ?? bMap['title'] ?? '')
                .toString(),
            description:
                (nested['description'] ?? bMap['description'] ?? '').toString(),
            achievementCriteria:
                (nested['achievementCriteria'] ?? bMap['achievementCriteria'])
                    ?.toString(),
            quarter: ((nested['quarter'] ?? bMap['quarter']) as num?)?.toInt(),
            year: ((nested['year'] ?? bMap['year']) as num?)?.toInt(),
          );
        })
        .where((b) => b.title.isNotEmpty)
        .toList();

    final marksEarned = ((json['creditsEarned'] ??
                json['challengeMarks'] ??
                json['userPoints']) as num?)
            ?.toInt() ??
        0;

    return HomeDashboardDto(
      continueLesson: continueLesson,
      continueLearning: continueLearning,
      recommendedProduct: resolvedProduct,
      challenge: resolvedChallenge,
      objection: resolvedObjection,
      recentMaterials: finalMaterials,
      latestUpdates: HomeUpdateDto.listFromJson(json['latestUpdates']),
      upcomingQuizzes: UpcomingQuizDto.listFromJson(json['upcomingQuizzes']),
      upcomingChallenge: UpcomingChallengeDto.tryFromJson(
        json['upcomingChallenge'],
      ),
      stats: RepStatsDto(
        points: marksEarned,
        creditsEarned: marksEarned,
        streakDays: (json['currentStreak'] as num?)?.toInt() ?? 0,
        quizzesCompleted: (json['completedQuizzes'] as num?)?.toInt() ?? 0,
        monthlySubmissions: (json['monthlySubmissions'] as num?)?.toInt() ?? 0,
        completedLessons: ((individualProgress?['completedLessons'] ??
                    lessonProgressMap?['completedLessons']) as num?)
                ?.toInt() ??
            0,
        totalLessons: ((individualProgress?['totalLessons'] ??
                    lessonProgressMap?['totalLessons']) as num?)
                ?.toInt() ??
            0,
        quarterlyBadges: parsedBadges,
      ),
      unreadNotificationCount:
          (json['relevantNotificationCount'] as num?)?.toInt() ?? 0,
      banners: parseBanners(json['homeBanners']),
    );
  }

  /// Cache shape. Everything the Home screen renders is written here so an
  /// offline start shows the same content the rep saw last time.
  Map<String, dynamic> toJson() => {
        'continue_lesson': continueLesson?.toJson(),
        'continue_learning': continueLearning?.toJson(),
        'recommended_product': recommendedProduct?.toJson(),
        'challenge': challenge.toJson(),
        'objection': objection.toJson(),
        'recent_materials': recentMaterials.map((e) => e.toJson()).toList(),
        'latest_updates': latestUpdates.map((e) => e.toJson()).toList(),
        'upcoming_quizzes': upcomingQuizzes.map((e) => e.toJson()).toList(),
        if (upcomingChallenge != null)
          'upcoming_challenge': upcomingChallenge!.toJson(),
        'stats': stats.toJson(),
        'unread_notification_count': unreadNotificationCount,
        'banners': banners
            .map((b) => {
                  'imageUrl': b.imageUrl,
                  if (b.title != null) 'title': b.title,
                  if (b.targetRoute != null) 'targetRoute': b.targetRoute,
                  if (b.subtitle != null) 'subtitle': b.subtitle,
                  if (b.buttonLabel != null) 'buttonLabel': b.buttonLabel,
                  if (b.placement != null) 'placement': b.placement,
                  if (b.targetType != null) 'targetType': b.targetType,
                  if (b.targetId != null) 'targetId': b.targetId,
                  if (b.productName != null) 'productName': b.productName,
                  if (b.productBoxImageUrl != null)
                    'productBoxImageUrl': b.productBoxImageUrl,
                })
            .toList(),
      };

  HomeDashboardEntity toDomain() => HomeDashboardEntity(
        continueLesson: continueLesson?.toDomain(),
        continueLearning: continueLearning?.toDomain(),
        recommendedProduct: recommendedProduct?.toDomain(),
        challenge: challenge.toDomain(),
        objection: objection.toDomain(),
        recentMaterials: recentMaterials.map((e) => e.toDomain()).toList(),
        latestUpdates: latestUpdates.map((e) => e.toDomain()).toList(),
        upcomingQuizzes: upcomingQuizzes.map((e) => e.toDomain()).toList(),
        upcomingChallenge: upcomingChallenge?.toDomain(),
        stats: stats.toDomain(),
        unreadNotificationCount: unreadNotificationCount,
        banners: banners,
      );
}

/// Continue Learning item: a lesson or a material.
class ContinueLearningDto {
  final String id;
  final String productName;
  final String lessonTitle;
  final double progress;
  final int totalModules;
  final int completedModules;
  final int? estimatedMinutes;
  final ContinueLearningType type;
  final String source;
  final String? description;
  final String? imageUrl;
  final String? fileUrl;
  final String? mimeType;
  final String? materialType;
  final int? version;
  final bool isNewEdition;
  final String? productId;
  final int? pointsReward;
  final bool isCompleted;
  final DateTime? lastOpenedAt;

  const ContinueLearningDto({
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

  factory ContinueLearningDto.fromJson(Map<String, dynamic> json) {
    final rawType = (json['type'] ?? json['contentType'])?.toString();
    final type = rawType == 'material'
        ? ContinueLearningType.material
        : ContinueLearningType.lesson;

    final rawSource = (json['source'] ?? json['continueSource'])?.toString();
    final source = rawSource == ContinueLearningSource.lastOpened
        ? ContinueLearningSource.lastOpened
        : ContinueLearningSource.nextIncomplete;

    // Lesson progress arrives nested (`progress` object) on the new contract,
    // and flat (`completed_modules` / `total_modules`) on cached/legacy maps.
    final rawProgress = json['progress'];
    var completed = (json['completed_modules'] as num?)?.toInt() ?? 0;
    var total = math.max(0, (json['total_modules'] as num?)?.toInt() ?? 0);
    double? nestedPercentage;
    if (rawProgress is Map) {
      completed = ((rawProgress['completedLessons'] ??
                  rawProgress['completed_modules']) as num?)
              ?.toInt() ??
          completed;
      total = math.max(
        0,
        ((rawProgress['totalLessons'] ?? rawProgress['total_modules']) as num?)
                ?.toInt() ??
            total,
      );
      final pct = (rawProgress['progressPercentage'] as num?)?.toDouble();
      if (pct != null) nestedPercentage = (pct / 100).clamp(0.0, 1.0);
    }

    final flatProgress = rawProgress is num ? rawProgress.toDouble() : null;
    final derivedProgress = nestedPercentage ??
        flatProgress ??
        (total > 0 ? (completed / total).clamp(0.0, 1.0) : 0.0);

    final rawLastOpened =
        (json['lastOpenedAt'] ?? json['last_opened_at'])?.toString();

    return ContinueLearningDto(
      id: json['id']?.toString() ?? '',
      productName: json['product_name']?.toString() ??
          json['productName']?.toString() ??
          '',
      lessonTitle: json['lesson_title']?.toString() ??
          json['title']?.toString() ??
          '',
      progress: derivedProgress,
      totalModules: total,
      completedModules: completed,
      estimatedMinutes:
          (json['estimated_minutes'] as num?)?.toInt() ??
              (json['estimatedMinutes'] as num?)?.toInt(),
      type: type,
      source: source,
      description: (json['description'] ?? json['summary'])?.toString(),
      imageUrl: (json['imageUrl'] ?? json['image_url'] ?? json['thumbnailUrl'])
          ?.toString(),
      fileUrl: (json['fileUrl'] ?? json['file_url'])?.toString(),
      mimeType: (json['mimeType'] ?? json['mime_type'])?.toString(),
      materialType:
          (json['materialType'] ?? json['material_type'])?.toString(),
      version: (json['version'] as num?)?.toInt(),
      isNewEdition:
          (json['isNewEdition'] as bool?) ?? ((json['version'] as num?) ?? 1) > 1,
      productId: (json['productId'] ?? json['product_id'])?.toString(),
      pointsReward: (json['pointsReward'] as num?)?.toInt(),
      isCompleted: (json['isCompleted'] as bool?) ??
          (json['is_completed'] as bool?) ??
          false,
      lastOpenedAt:
          rawLastOpened == null ? null : DateTime.tryParse(rawLastOpened),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'product_name': productName,
        'lesson_title': lessonTitle,
        'progress': progress,
        'total_modules': totalModules,
        'completed_modules': completedModules,
        if (estimatedMinutes != null) 'estimated_minutes': estimatedMinutes,
        'type': type.name,
        'source': source,
        if (description != null) 'description': description,
        if (imageUrl != null) 'image_url': imageUrl,
        if (fileUrl != null) 'file_url': fileUrl,
        if (mimeType != null) 'mime_type': mimeType,
        if (materialType != null) 'material_type': materialType,
        if (version != null) 'version': version,
        if (isNewEdition) 'isNewEdition': isNewEdition,
        if (productId != null) 'product_id': productId,
        if (pointsReward != null) 'points_reward': pointsReward,
        if (isCompleted) 'is_completed': isCompleted,
        if (lastOpenedAt != null)
          'last_opened_at': lastOpenedAt!.toIso8601String(),
      };

  ContinueLearningEntity toDomain() => ContinueLearningEntity(
        id: id,
        productName: productName,
        lessonTitle: lessonTitle,
        progress: progress,
        totalModules: totalModules,
        completedModules: completedModules,
        estimatedMinutes: estimatedMinutes,
        type: type,
        source: source,
        description: description,
        imageUrl: imageUrl,
        fileUrl: fileUrl,
        mimeType: mimeType,
        materialType: materialType,
        version: version,
        isNewEdition: isNewEdition,
        productId: productId,
        pointsReward: pointsReward,
        isCompleted: isCompleted,
        lastOpenedAt: lastOpenedAt,
      );
}

/// One row of `latestUpdates`.
class HomeUpdateDto {
  final HomeUpdateKind kind;
  final String id;
  final String title;
  final String? subtitle;
  final String? imageUrl;
  final bool isNewEdition;
  final DateTime? occurredAt;
  final String? fileUrl;
  final String? mimeType;
  final String? materialType;
  final int? version;
  final String? productName;
  final String? targetType;
  final String? targetId;
  final String? targetRoute;

  const HomeUpdateDto({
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

  static List<HomeUpdateDto> listFromJson(Object? raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map<dynamic, dynamic>>()
        .map((m) => HomeUpdateDto.fromJson(Map<String, dynamic>.from(m)))
        .where((u) => u.id.isNotEmpty && u.title.isNotEmpty)
        .toList();
  }

  factory HomeUpdateDto.fromJson(Map<String, dynamic> json) {
    final rawKind = (json['kind'] ?? json['type'])?.toString();
    final rawDate = (json['occurredAt'] ??
            json['updatedAt'] ??
            json['createdAt'] ??
            json['publishedAt'])
        ?.toString();
    return HomeUpdateDto(
      kind: rawKind == 'announcement'
          ? HomeUpdateKind.announcement
          : HomeUpdateKind.material,
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      subtitle: (json['subtitle'] ?? json['description'] ?? json['productName'])
          ?.toString(),
      imageUrl: (json['imageUrl'] ??
              json['thumbnailUrl'] ??
              json['image_url'])
          ?.toString(),
      isNewEdition: (json['isNewEdition'] as bool?) ?? false,
      occurredAt: rawDate == null ? null : DateTime.tryParse(rawDate),
      fileUrl: (json['fileUrl'] ?? json['file_url'])?.toString(),
      mimeType: (json['mimeType'] ?? json['mime_type'])?.toString(),
      materialType:
          (json['materialType'] ?? json['material_type'])?.toString(),
      version: (json['version'] as num?)?.toInt(),
      productName: json['productName']?.toString(),
      targetType: (json['targetType'] ?? json['target_type'])?.toString(),
      targetId: (json['targetId'] ?? json['target_id'])?.toString(),
      targetRoute: (json['targetRoute'] ?? json['target_route'])?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'kind': kind.name,
        'id': id,
        'title': title,
        if (subtitle != null) 'subtitle': subtitle,
        if (imageUrl != null) 'image_url': imageUrl,
        if (isNewEdition) 'isNewEdition': isNewEdition,
        if (occurredAt != null) 'occurred_at': occurredAt!.toIso8601String(),
        if (fileUrl != null) 'file_url': fileUrl,
        if (mimeType != null) 'mime_type': mimeType,
        if (materialType != null) 'material_type': materialType,
        if (version != null) 'version': version,
        if (productName != null) 'product_name': productName,
        if (targetType != null) 'target_type': targetType,
        if (targetId != null) 'target_id': targetId,
        if (targetRoute != null) 'target_route': targetRoute,
      };

  HomeUpdateEntity toDomain() => HomeUpdateEntity(
        kind: kind,
        id: id,
        title: title,
        subtitle: subtitle,
        imageUrl: imageUrl,
        isNewEdition: isNewEdition,
        occurredAt: occurredAt,
        fileUrl: fileUrl,
        mimeType: mimeType,
        materialType: materialType,
        version: version,
        productName: productName,
        targetType: targetType,
        targetId: targetId,
        targetRoute: targetRoute,
      );
}

/// One row of `upcomingQuizzes`.
class UpcomingQuizDto {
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

  const UpcomingQuizDto({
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

  static List<UpcomingQuizDto> listFromJson(Object? raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map<dynamic, dynamic>>()
        .map((m) => UpcomingQuizDto.fromJson(Map<String, dynamic>.from(m)))
        .where((q) => q.id.isNotEmpty && q.title.isNotEmpty)
        .toList();
  }

  factory UpcomingQuizDto.fromJson(Map<String, dynamic> json) {
    final rawStatus = (json['status'] ?? json['quizStatus'])?.toString();
    final rawStart = (json['startDate'] ?? json['start_date'])?.toString();
    final rawEnd = (json['endDate'] ?? json['end_date'])?.toString();
    return UpcomingQuizDto(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      status: rawStatus == 'upcoming'
          ? QuizAvailability.upcoming
          : QuizAvailability.open,
      startDate: rawStart == null ? null : DateTime.tryParse(rawStart),
      endDate: rawEnd == null ? null : DateTime.tryParse(rawEnd),
      questionsCount: ((json['questionsCount'] ?? json['questions_count'])
                  as num?)
              ?.toInt() ??
          0,
      challengeMarksReward:
          ((json['challengeMarksReward'] ?? json['challenge_marks_reward'])
                      as num?)
                  ?.toInt() ??
              0,
      imageUrl: (json['imageUrl'] ?? json['image_url'])?.toString(),
      productName: (json['productName'] ?? json['product_name'])?.toString(),
      lessonTitle: (json['lessonTitle'] ?? json['lesson_title'])?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'status': status.name,
        if (startDate != null) 'start_date': startDate!.toIso8601String(),
        if (endDate != null) 'end_date': endDate!.toIso8601String(),
        'questions_count': questionsCount,
        'challenge_marks_reward': challengeMarksReward,
        if (imageUrl != null) 'image_url': imageUrl,
        if (productName != null) 'product_name': productName,
        if (lessonTitle != null) 'lesson_title': lessonTitle,
      };

  UpcomingQuizEntity toDomain() => UpcomingQuizEntity(
        id: id,
        title: title,
        status: status,
        startDate: startDate,
        endDate: endDate,
        questionsCount: questionsCount,
        challengeMarksReward: challengeMarksReward,
        imageUrl: imageUrl,
        productName: productName,
        lessonTitle: lessonTitle,
      );
}

/// `upcomingChallenge`: the next challenge whose start date is in the future.
class UpcomingChallengeDto {
  final String id;
  final String title;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? imageUrl;
  final String? description;

  const UpcomingChallengeDto({
    required this.id,
    required this.title,
    this.startDate,
    this.endDate,
    this.imageUrl,
    this.description,
  });

  static UpcomingChallengeDto? tryFromJson(Object? raw) {
    if (raw is! Map) return null;
    final dto = UpcomingChallengeDto.fromJson(Map<String, dynamic>.from(raw));
    if (dto.id.isEmpty && dto.title.isEmpty) return null;
    return dto;
  }

  factory UpcomingChallengeDto.fromJson(Map<String, dynamic> json) {
    final rawStart = (json['startDate'] ?? json['start_date'])?.toString();
    final rawEnd = (json['endDate'] ?? json['end_date'])?.toString();
    return UpcomingChallengeDto(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      startDate: rawStart == null ? null : DateTime.tryParse(rawStart),
      endDate: rawEnd == null ? null : DateTime.tryParse(rawEnd),
      imageUrl: (json['imageUrl'] ?? json['image_url'])?.toString(),
      description: json['description']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        if (startDate != null) 'start_date': startDate!.toIso8601String(),
        if (endDate != null) 'end_date': endDate!.toIso8601String(),
        if (imageUrl != null) 'image_url': imageUrl,
        if (description != null) 'description': description,
      };

  UpcomingChallengeEntity toDomain() => UpcomingChallengeEntity(
        id: id,
        title: title,
        startDate: startDate,
        endDate: endDate,
        imageUrl: imageUrl,
        description: description,
      );
}

class RecommendedProductDto {
  final String id;
  final String productName;
  final String therapeuticArea;
  final String description;
  final String? boxImageUrl;

  const RecommendedProductDto({
    required this.id,
    required this.productName,
    required this.therapeuticArea,
    required this.description,
    this.boxImageUrl,
  });

  factory RecommendedProductDto.fromJson(Map<String, dynamic> json) =>
      RecommendedProductDto(
        id: json['id']?.toString() ?? '',
        productName: json['product_name']?.toString() ??
            json['name']?.toString() ??
            '',
        therapeuticArea: json['therapeuticAreaName']?.toString() ??
            json['therapeutic_area']?.toString() ??
            json['therapeuticArea']?.toString() ??
            '',
        description: json['description']?.toString() ??
            json['keyMessage']?.toString() ??
            '',
        boxImageUrl:
            json['box_image_url']?.toString() ?? json['boxImageUrl']?.toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'product_name': productName,
        'therapeutic_area': therapeuticArea,
        'description': description,
        if (boxImageUrl != null) 'box_image_url': boxImageUrl,
      };

  RecommendedProductEntity toDomain() => RecommendedProductEntity(
        id: id,
        productName: productName,
        therapeuticArea: therapeuticArea,
        description: description,
        boxImageUrl: boxImageUrl,
      );
}

class MonthlyChallengeDto {
  final String id;
  final String title;
  final int daysLeft;
  final double progress;
  final int currentRank;
  final int totalParticipants;
  final String scopeName;
  final String? imageUrl;

  const MonthlyChallengeDto({
    required this.id,
    required this.title,
    required this.daysLeft,
    required this.progress,
    required this.currentRank,
    required this.totalParticipants,
    this.scopeName = '',
    this.imageUrl,
  });

  factory MonthlyChallengeDto.fromJson(Map<String, dynamic> json) {
    final userProgress = json['userProgress'];
    double parsedProgress = (json['progress'] as num?)?.toDouble() ?? 0.0;
    if (userProgress is Map) {
      final pct = (userProgress['percentage'] as num?)?.toDouble();
      if (pct != null) {
        parsedProgress = (pct / 100.0).clamp(0.0, 1.0);
      } else {
        final cur = ((userProgress['currentChallengeMarks'] ??
                    userProgress['currentPoints']) as num?)
                ?.toDouble() ??
            0.0;
        final target = ((userProgress['targetChallengeMarks'] ??
                    userProgress['targetPoints']) as num?)
                ?.toDouble() ??
            1.0;
        parsedProgress = target > 0 ? (cur / target).clamp(0.0, 1.0) : 0.0;
      }
    }

    int parsedDaysLeft = (json['days_left'] as num?)?.toInt() ?? 0;
    if (json['days_left'] == null && json['endDate'] != null) {
      final endDate = DateTime.tryParse(json['endDate'].toString());
      if (endDate != null) {
        parsedDaysLeft = math.max(0, endDate.difference(DateTime.now()).inDays);
      }
    }

    final rawScopeName = (json['scopeName'] ??
            json['scope_name'] ??
            json['rankScope'] ??
            json['scope'])
        ?.toString()
        .trim();
    final scopeName =
        (rawScopeName != null && rawScopeName.isNotEmpty) ? rawScopeName : '';

    return MonthlyChallengeDto(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      daysLeft: parsedDaysLeft,
      progress: parsedProgress,
      currentRank: (json['current_rank'] as num?)?.toInt() ??
          (json['currentChallengeRank'] as num?)?.toInt() ??
          0,
      totalParticipants: (json['total_participants'] as num?)?.toInt() ??
          (json['totalParticipants'] as num?)?.toInt() ??
          0,
      scopeName: scopeName,
      imageUrl: (json['imageUrl'] ?? json['image_url'])?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'days_left': daysLeft,
        'progress': progress,
        'current_rank': currentRank,
        'total_participants': totalParticipants,
        'scope_name': scopeName,
        if (imageUrl != null) 'image_url': imageUrl,
      };

  MonthlyChallengeEntity toDomain() => MonthlyChallengeEntity(
        id: id,
        title: title,
        daysLeft: daysLeft,
        progress: progress,
        currentRank: currentRank,
        totalParticipants: totalParticipants,
        scopeName: scopeName,
        imageUrl: imageUrl,
      );
}

class DoctorObjectionDto {
  final String id;
  final String doctorQuote;
  final String doctorName;
  final String specialty;
  final String productConcerned;
  final String responseSummary;

  const DoctorObjectionDto({
    required this.id,
    required this.doctorQuote,
    required this.doctorName,
    required this.specialty,
    required this.productConcerned,
    required this.responseSummary,
  });

  factory DoctorObjectionDto.fromJson(Map<String, dynamic> json) =>
      DoctorObjectionDto(
        id: json['id']?.toString() ?? '',
        doctorQuote: json['doctor_quote']?.toString() ??
            json['doctorQuote']?.toString() ??
            '',
        doctorName: json['doctor_name']?.toString() ??
            json['doctorName']?.toString() ??
            '',
        specialty: json['specialty']?.toString() ??
            json['doctorSpecialty']?.toString() ??
            '',
        productConcerned: json['product_concerned']?.toString() ??
            json['productName']?.toString() ??
            '',
        responseSummary: json['response_summary']?.toString() ??
            json['recommendedResponse']?.toString() ??
            '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'doctor_quote': doctorQuote,
        'doctor_name': doctorName,
        'specialty': specialty,
        'product_concerned': productConcerned,
        'response_summary': responseSummary,
      };

  DoctorObjectionEntity toDomain() => DoctorObjectionEntity(
        id: id,
        doctorQuote: doctorQuote,
        doctorName: doctorName,
        specialty: specialty,
        productConcerned: productConcerned,
        responseSummary: responseSummary,
      );
}

class MaterialUpdateDto {
  final String id;
  final String title;
  final String specialty;
  final String badgeType;
  final String updatedAt;
  final String? thumbnailUrl;
  final String? fileUrl;

  const MaterialUpdateDto({
    required this.id,
    required this.title,
    required this.specialty,
    required this.badgeType,
    required this.updatedAt,
    this.thumbnailUrl,
    this.fileUrl,
  });

  factory MaterialUpdateDto.fromJson(Map<String, dynamic> json) {
    final createdIso = json['updated_at']?.toString() ??
        json['createdAt']?.toString() ??
        DateTime.now().toIso8601String();
    final createdAt = DateTime.tryParse(createdIso) ?? DateTime.now();
    final isRecent = DateTime.now().difference(createdAt).inDays <= 7;
    final version = (json['version'] as num?)?.toInt() ?? 1;

    final rawBadge = json['badge_type']?.toString() ??
        (version > 1 ? 'updated' : (isRecent ? 'new' : 'updated'));

    return MaterialUpdateDto(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      specialty: json['specialty']?.toString() ??
          json['productName']?.toString() ??
          json['type']?.toString() ??
          '',
      badgeType: rawBadge,
      updatedAt: createdIso,
      thumbnailUrl:
          json['thumbnail_url']?.toString() ?? json['thumbnailUrl']?.toString(),
      fileUrl: json['file_url']?.toString() ?? json['fileUrl']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'specialty': specialty,
        'badge_type': badgeType,
        'updated_at': updatedAt,
        if (thumbnailUrl != null) 'thumbnail_url': thumbnailUrl,
        if (fileUrl != null) 'file_url': fileUrl,
      };

  MaterialUpdateEntity toDomain() => MaterialUpdateEntity(
        id: id,
        title: title,
        specialty: specialty,
        badgeType: badgeType == 'new' || badgeType == 'newRelease'
            ? MaterialBadgeType.newRelease
            : MaterialBadgeType.updated,
        updatedAt: DateTime.tryParse(updatedAt) ?? DateTime.now(),
        thumbnailUrl: thumbnailUrl,
        fileUrl: fileUrl,
      );
}

class RepStatsDto {
  final int points;
  final int streakDays;
  final int quizzesCompleted;
  final int creditsEarned;
  final int monthlySubmissions;
  final int completedLessons;
  final int totalLessons;
  final List<QuarterlyBadgeSummaryEntity> quarterlyBadges;

  const RepStatsDto({
    required this.points,
    required this.streakDays,
    required this.quizzesCompleted,
    this.creditsEarned = 0,
    this.monthlySubmissions = 0,
    this.completedLessons = 0,
    this.totalLessons = 0,
    this.quarterlyBadges = const [],
  });

  factory RepStatsDto.fromJson(Map<String, dynamic> json) {
    final marks = ((json['challengeMarks'] ??
                json['creditsEarned'] ??
                json['points'] ??
                json['userPoints']) as num?)
            ?.toInt() ??
        0;
    return RepStatsDto(
      points: marks,
      creditsEarned: (json['creditsEarned'] as num?)?.toInt() ?? marks,
      streakDays: (json['streak_days'] as num?)?.toInt() ??
          (json['currentStreak'] as num?)?.toInt() ??
          0,
      quizzesCompleted: (json['quizzes_completed'] as num?)?.toInt() ??
          (json['completedQuizzes'] as num?)?.toInt() ??
          0,
      monthlySubmissions:
          (json['monthly_submissions'] as num?)?.toInt() ??
              (json['monthlySubmissions'] as num?)?.toInt() ??
              0,
      completedLessons:
          (json['completed_lessons'] as num?)?.toInt() ?? 0,
      totalLessons:
          (json['total_lessons'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'points': points,
        'creditsEarned': creditsEarned,
        'streak_days': streakDays,
        'quizzes_completed': quizzesCompleted,
        'monthly_submissions': monthlySubmissions,
        'completed_lessons': completedLessons,
        'total_lessons': totalLessons,
      };

  RepStatsEntity toDomain() => RepStatsEntity(
        points: points,
        creditsEarned: creditsEarned,
        streakDays: streakDays,
        quizzesCompleted: quizzesCompleted,
        monthlySubmissions: monthlySubmissions,
        completedLessons: completedLessons,
        totalLessons: totalLessons,
        quarterlyBadges: quarterlyBadges,
      );
}
