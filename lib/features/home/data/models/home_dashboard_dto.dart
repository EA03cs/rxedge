import 'dart:math' as math;
import '../../domain/entities/home_dashboard_entity.dart';

/// DTOs for RxEdge Home Dashboard
/// Supports both `D:\Backend\rxedge` `GET /dashboard/home` JSON shape and
/// cached/test snake_case maps seamlessly.
class HomeDashboardDto {
  final ContinueLearningDto? continueLesson;
  final RecommendedProductDto? recommendedProduct;

  /// Newest products, newest first; empty when the backend sends none.
  final List<RecommendedProductDto> latestProducts;
  final List<HomeBannerEntity> spotlightBanners;
  final List<HomeSectionDto> homeSections;

  final MonthlyChallengeDto challenge;
  final DoctorObjectionDto objection;
  final List<MaterialUpdateDto> recentMaterials;
  final RepStatsDto stats;
  final int unreadNotificationCount;
  final List<HomeBannerEntity> banners;

  /// New/updated materials and announcements, newest first.
  final List<HomeUpdateEntity> latestUpdates;

  /// Quizzes the rep can still take: open first, then upcoming.
  final List<UpcomingQuizEntity> upcomingQuizzes;

  /// The next scheduled challenge, when the backend announces one.
  final UpcomingChallengeEntity? upcomingChallenge;

  const HomeDashboardDto({
    this.continueLesson,
    this.recommendedProduct,
    this.latestProducts = const [],
    this.spotlightBanners = const [],
    this.homeSections = const [],
    required this.challenge,
    required this.objection,
    required this.recentMaterials,
    required this.stats,
    this.unreadNotificationCount = 0,
    this.banners = const [],
    this.latestUpdates = const [],
    this.upcomingQuizzes = const [],
    this.upcomingChallenge,
  });

  /// Newest products, same shape as `recommended_product`. Absent or empty
  /// means the backend has nothing to show.
  static List<RecommendedProductDto> parseLatestProducts(Object? raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map<dynamic, dynamic>>()
        .map((e) => RecommendedProductDto.fromJson(Map<String, dynamic>.from(e)))
        .where((p) => p.id.isNotEmpty && p.productName.trim().isNotEmpty)
        .toList();
  }

  /// Latest updates: materials re-issued or published, plus announcements.
  /// Accepts the camelCase backend rows and the snake_case cached ones.
  static List<HomeUpdateEntity> parseLatestUpdates(Object? raw) {
    if (raw is! List) return const [];
    return raw.whereType<Map<dynamic, dynamic>>().map((e) {
      final m = Map<String, dynamic>.from(e);
      final kind = (m['kind'] ?? m['type'])?.toString().toLowerCase() ==
              'announcement'
          ? HomeUpdateKind.announcement
          : HomeUpdateKind.material;
      final occurredRaw = m['occurredAt'] ??
          m['occurred_at'] ??
          m['updatedAt'] ??
          m['updated_at'] ??
          m['createdAt'] ??
          m['created_at'];
      return HomeUpdateEntity(
        kind: kind,
        id: m['id']?.toString() ?? '',
        title: (m['title'] ?? m['name'] ?? '').toString(),
        subtitle: (m['subtitle'] ?? m['description'])?.toString(),
        imageUrl:
            (m['imageUrl'] ?? m['image_url'] ?? m['thumbnailUrl'])?.toString(),
        isNewEdition:
            m['isNewEdition'] == true || m['is_new_edition'] == true,
        occurredAt: occurredRaw == null
            ? null
            : DateTime.tryParse(occurredRaw.toString()),
        fileUrl: (m['fileUrl'] ?? m['file_url'])?.toString(),
        mimeType: (m['mimeType'] ?? m['mime_type'])?.toString(),
        materialType: (m['materialType'] ?? m['material_type'])?.toString(),
        version: (m['version'] as num?)?.toInt(),
        productName: (m['productName'] ?? m['product_name'])?.toString(),
        targetType: (m['targetType'] ?? m['target_type'])?.toString(),
        targetId: (m['targetId'] ?? m['target_id'])?.toString(),
        targetRoute: (m['targetRoute'] ?? m['target_route'])?.toString(),
      );
    }).where((u) => u.title.trim().isNotEmpty).toList();
  }

  /// Quizzes the rep can still take, open ones first.
  static List<UpcomingQuizEntity> parseQuizzes(Object? raw) {
    if (raw is! List) return const [];
    DateTime? parseDate(Object? v) =>
        v == null ? null : DateTime.tryParse(v.toString());
    return raw.whereType<Map<dynamic, dynamic>>().map((e) {
      final m = Map<String, dynamic>.from(e);
      final status =
          (m['status'] ?? m['availability'])?.toString().toLowerCase();
      return UpcomingQuizEntity(
        id: m['id']?.toString() ?? '',
        title: (m['title'] ?? m['name'] ?? '').toString(),
        status: status == 'upcoming'
            ? QuizAvailability.upcoming
            : QuizAvailability.open,
        startDate: parseDate(m['startDate'] ?? m['start_date']),
        endDate: parseDate(m['endDate'] ?? m['end_date']),
        questionsCount: ((m['questionsCount'] ??
                    m['questions_count'] ??
                    m['questions']) as num?)
                ?.toInt() ??
            0,
        challengeMarksReward: ((m['challengeMarksReward'] ??
                    m['challenge_marks_reward'] ??
                    m['challengeMarks']) as num?)
                ?.toInt() ??
            0,
        imageUrl: (m['imageUrl'] ?? m['image_url'])?.toString(),
        productName: (m['productName'] ?? m['product_name'])?.toString(),
        lessonTitle: (m['lessonTitle'] ?? m['lesson_title'])?.toString(),
      );
    }).where((q) => q.title.trim().isNotEmpty).toList();
  }

  /// The next scheduled challenge, if the backend announces one.
  static UpcomingChallengeEntity? parseUpcomingChallenge(Object? raw) {
    if (raw is! Map) return null;
    final m = Map<String, dynamic>.from(raw);
    final title = (m['title'] ?? m['name'] ?? '').toString();
    if (title.trim().isEmpty) return null;
    DateTime? parseDate(Object? v) =>
        v == null ? null : DateTime.tryParse(v.toString());
    return UpcomingChallengeEntity(
      id: m['id']?.toString() ?? '',
      title: title,
      startDate: parseDate(m['startDate'] ?? m['start_date']),
      endDate: parseDate(m['endDate'] ?? m['end_date']),
      imageUrl: (m['imageUrl'] ?? m['image_url'])?.toString(),
      description: (m['description'] ?? m['subtitle'])?.toString(),
    );
  }

  static Map<String, dynamic> updateToJson(HomeUpdateEntity u) => {
        'kind':
            u.kind == HomeUpdateKind.announcement ? 'announcement' : 'material',
        'id': u.id,
        'title': u.title,
        if (u.subtitle != null) 'subtitle': u.subtitle,
        if (u.imageUrl != null) 'imageUrl': u.imageUrl,
        if (u.isNewEdition) 'isNewEdition': true,
        if (u.occurredAt != null) 'occurredAt': u.occurredAt!.toIso8601String(),
        if (u.fileUrl != null) 'fileUrl': u.fileUrl,
        if (u.mimeType != null) 'mimeType': u.mimeType,
        if (u.materialType != null) 'materialType': u.materialType,
        if (u.version != null) 'version': u.version,
        if (u.productName != null) 'productName': u.productName,
        if (u.targetType != null) 'targetType': u.targetType,
        if (u.targetId != null) 'targetId': u.targetId,
        if (u.targetRoute != null) 'targetRoute': u.targetRoute,
      };

  static Map<String, dynamic> quizToJson(UpcomingQuizEntity q) => {
        'id': q.id,
        'title': q.title,
        'status': q.status == QuizAvailability.upcoming ? 'upcoming' : 'open',
        if (q.startDate != null) 'startDate': q.startDate!.toIso8601String(),
        if (q.endDate != null) 'endDate': q.endDate!.toIso8601String(),
        'questionsCount': q.questionsCount,
        'challengeMarksReward': q.challengeMarksReward,
        if (q.imageUrl != null) 'imageUrl': q.imageUrl,
        if (q.productName != null) 'productName': q.productName,
        if (q.lessonTitle != null) 'lessonTitle': q.lessonTitle,
      };

  static Map<String, dynamic> upcomingChallengeToJson(
          UpcomingChallengeEntity c) =>
      {
        'id': c.id,
        'title': c.title,
        if (c.startDate != null) 'startDate': c.startDate!.toIso8601String(),
        if (c.endDate != null) 'endDate': c.endDate!.toIso8601String(),
        if (c.imageUrl != null) 'imageUrl': c.imageUrl,
        if (c.description != null) 'description': c.description,
      };

  /// Null-safe: absent/invalid `homeBanners` (backend not migrated) -> [].
  static List<HomeBannerEntity> parseBanners(Object? raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map<dynamic, dynamic>>()
        .map((m) {
          final product =
              m['product'] is Map ? Map<dynamic, dynamic>.from(m['product'] as Map) : null;
          return HomeBannerEntity(
            imageUrl: (m['imageUrl'] ?? m['image_url'] ?? '').toString(),
            title: m['title']?.toString(),
            targetRoute: (m['targetRoute'] ?? m['target_route'])?.toString(),
            subtitle: m['subtitle']?.toString(),
            buttonLabel: (m['buttonLabel'] ?? m['button_label'])?.toString(),
            placement: m['placement']?.toString(),
            targetType:
                (m['targetType'] ?? m['target_type'])?.toString(),
            targetId: (m['targetId'] ?? m['target_id'])?.toString(),
            productName: (m['productName'] ??
                    m['product_name'] ??
                    product?['name'] ??
                    product?['productName'])
                ?.toString(),
            productBoxImageUrl: (m['productBoxImageUrl'] ??
                    m['product_box_image_url'] ??
                    product?['boxImageUrl'])
                ?.toString(),
            productId: (m['productId'] ??
                    m['product_id'] ??
                    product?['id'])
                ?.toString(),
            productVideoUrl: (m['productVideoUrl'] ??
                    m['product_video_url'] ??
                    product?['videoUrl'] ??
                    product?['video_url'])
                ?.toString(),
          );
        })
        .where((b) => b.imageUrl.isNotEmpty)
        .toList();
  }

  /// The admin layout: `{ sections: [{ key, visible, order }] }`. A missing or
  /// malformed layout yields an empty list, which Home reads as "built-in
  /// order, everything visible".
  static List<HomeSectionDto> parseHomeSections(Object? raw) {
    final map = raw is Map
        ? Map<dynamic, dynamic>.from(raw)
        : const <dynamic, dynamic>{};
    final sections = map['sections'];
    if (sections is! List) return const [];
    final parsed = <HomeSectionDto>[];
    for (final entry in sections.whereType<Map<dynamic, dynamic>>()) {
      final key = (entry['key'] ?? '').toString().trim();
      if (key.isEmpty) continue;
      parsed.add(
        HomeSectionDto(
          key: key,
          visible: entry['visible'] != false,
          order: (entry['order'] as num?)?.toInt() ?? parsed.length,
        ),
      );
    }
    parsed.sort((a, b) => a.order.compareTo(b.order));
    return parsed;
  }

  /// Inverse of [parseBanners] so a cached dashboard keeps its banners.
  static Map<String, dynamic> bannerToJson(HomeBannerEntity b) => {
        'imageUrl': b.imageUrl,
        if (b.title != null) 'title': b.title,
        if (b.targetRoute != null) 'targetRoute': b.targetRoute,
        if (b.subtitle != null) 'subtitle': b.subtitle,
        if (b.buttonLabel != null) 'buttonLabel': b.buttonLabel,
        if (b.placement != null) 'placement': b.placement,
        if (b.targetType != null) 'targetType': b.targetType,
        if (b.targetId != null) 'targetId': b.targetId,
        if (b.productId != null) 'productId': b.productId,
        if (b.productVideoUrl != null) 'productVideoUrl': b.productVideoUrl,
        if (b.productName != null) 'productName': b.productName,
        if (b.productBoxImageUrl != null)
          'productBoxImageUrl': b.productBoxImageUrl,
      };

  factory HomeDashboardDto.fromJson(Map<String, dynamic> json) {
    final bool isBackendPayload = json.containsKey('challengeMarks') ||
        json.containsKey('creditsEarned') ||
        json.containsKey('userPoints') ||
        json.containsKey('continueLearningLesson') ||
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
    final recommendedProduct = json['recommended_product'] is Map
        ? RecommendedProductDto.fromJson(
            Map<String, dynamic>.from(json['recommended_product'] as Map),
          )
        : null;
    final latestProducts =
        parseLatestProducts(json['latest_products'] ?? json['latestProducts']);
    final challenge = MonthlyChallengeDto.fromJson(
      Map<String, dynamic>.from(json['challenge'] as Map? ?? const {}),
    );
    final objection = DoctorObjectionDto.fromJson(
      Map<String, dynamic>.from(json['objection'] as Map? ?? const {}),
    );

    return HomeDashboardDto(
      continueLesson: continueLesson,
      recommendedProduct: recommendedProduct,
      latestProducts: latestProducts,
      challenge: challenge,
      objection: objection,
      recentMaterials: rawMaterials
          .whereType<Map<dynamic, dynamic>>()
          .map((e) => MaterialUpdateDto.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      stats: RepStatsDto.fromJson(
        Map<String, dynamic>.from(json['stats'] as Map? ?? const {}),
      ),
      unreadNotificationCount:
          (json['unread_notification_count'] as num?)?.toInt() ?? 0,
      banners: parseBanners(json['homeBanners']),
      spotlightBanners: parseBanners(json['spotlightBanners']),
      homeSections: parseHomeSections(json['homeLayout']),
      latestUpdates:
          parseLatestUpdates(json['latest_updates'] ?? json['latestUpdates']),
      upcomingQuizzes:
          parseQuizzes(json['upcoming_quizzes'] ?? json['upcomingQuizzes']),
      upcomingChallenge: parseUpcomingChallenge(
          json['upcoming_challenge'] ?? json['upcomingChallenge']),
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

    final latestProducts =
        parseLatestProducts(json['latestProducts'] ?? json['latest_products']);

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
      recommendedProduct: resolvedProduct,
      latestProducts: latestProducts,
      challenge: resolvedChallenge,
      objection: resolvedObjection,
      recentMaterials: finalMaterials,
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
      spotlightBanners: parseBanners(json['spotlightBanners']),
      homeSections: parseHomeSections(json['homeLayout']),
      latestUpdates:
          parseLatestUpdates(json['latestUpdates'] ?? json['latest_updates']),
      upcomingQuizzes:
          parseQuizzes(json['upcomingQuizzes'] ?? json['upcoming_quizzes']),
      upcomingChallenge: parseUpcomingChallenge(
          json['upcomingChallenge'] ?? json['upcoming_challenge']),
    );
  }

  Map<String, dynamic> toJson() => {
        'continue_lesson': continueLesson?.toJson(),
        'recommended_product': recommendedProduct?.toJson(),
        'latest_products': latestProducts.map((p) => p.toJson()).toList(),
        'challenge': challenge.toJson(),
        'objection': objection.toJson(),
        'recent_materials': recentMaterials.map((e) => e.toJson()).toList(),
        'stats': stats.toJson(),
        'unread_notification_count': unreadNotificationCount,
        'homeBanners': banners.map(HomeDashboardDto.bannerToJson).toList(),
        'spotlightBanners':
            spotlightBanners.map(HomeDashboardDto.bannerToJson).toList(),
        'home_sections': homeSections.map((s) => s.toJson()).toList(),
        'latest_updates':
            latestUpdates.map(HomeDashboardDto.updateToJson).toList(),
        'upcoming_quizzes':
            upcomingQuizzes.map(HomeDashboardDto.quizToJson).toList(),
        if (upcomingChallenge != null)
          'upcoming_challenge':
              HomeDashboardDto.upcomingChallengeToJson(upcomingChallenge!),
      };

  HomeDashboardEntity toDomain() => HomeDashboardEntity(
        continueLesson: continueLesson?.toDomain(),
        recommendedProduct: recommendedProduct?.toDomain(),
        latestProducts: latestProducts.map((p) => p.toDomain()).toList(),
        challenge: challenge.toDomain(),
        objection: objection.toDomain(),
        recentMaterials: recentMaterials.map((e) => e.toDomain()).toList(),
        stats: stats.toDomain(),
        unreadNotificationCount: unreadNotificationCount,
        banners: banners,
        spotlightBanners: spotlightBanners,
        homeSections: homeSections.map((s) => s.toDomain()).toList(),
        latestUpdates: latestUpdates,
        upcomingQuizzes: upcomingQuizzes,
        upcomingChallenge: upcomingChallenge,
      );
}

class ContinueLearningDto {
  final String id;
  final String productName;
  final String lessonTitle;
  final double progress;
  final int totalModules;
  final int completedModules;
  final int? estimatedMinutes;

  const ContinueLearningDto({
    required this.id,
    required this.productName,
    required this.lessonTitle,
    required this.progress,
    required this.totalModules,
    required this.completedModules,
    this.estimatedMinutes,
  });

  factory ContinueLearningDto.fromJson(Map<String, dynamic> json) {
    final completed = (json['completed_modules'] as num?)?.toInt() ?? 0;
    final total = math.max(0, (json['total_modules'] as num?)?.toInt() ?? 0);
    final rawProgress = (json['progress'] as num?)?.toDouble();
    final derivedProgress = rawProgress ??
        (total > 0 ? (completed / total).clamp(0.0, 1.0) : 0.0);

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
      };

  ContinueLearningEntity toDomain() => ContinueLearningEntity(
        id: id,
        productName: productName,
        lessonTitle: lessonTitle,
        progress: progress,
        totalModules: totalModules,
        completedModules: completedModules,
        estimatedMinutes: estimatedMinutes,
      );
}

class RecommendedProductDto {
  final String id;
  final String productName;
  final String therapeuticArea;
  final String description;
  final String? boxImageUrl;
  final String? videoUrl;

  const RecommendedProductDto({
    required this.id,
    required this.productName,
    required this.therapeuticArea,
    required this.description,
    this.boxImageUrl,
    this.videoUrl,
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
        videoUrl:
            json['video_url']?.toString() ?? json['videoUrl']?.toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'product_name': productName,
        'therapeutic_area': therapeuticArea,
        'description': description,
        if (boxImageUrl != null) 'box_image_url': boxImageUrl,
        if (videoUrl != null) 'video_url': videoUrl,
      };

  RecommendedProductEntity toDomain() => RecommendedProductEntity(
        id: id,
        productName: productName,
        therapeuticArea: therapeuticArea,
        description: description,
        boxImageUrl: boxImageUrl,
        videoUrl: videoUrl,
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

/// One Home section as the dashboard ordered it.
class HomeSectionDto {
  final String key;
  final bool visible;
  final int order;

  const HomeSectionDto({
    required this.key,
    this.visible = true,
    this.order = 0,
  });

  HomeSectionEntity toDomain() =>
      HomeSectionEntity(key: key, visible: visible, order: order);

  Map<String, dynamic> toJson() => {
        'key': key,
        'visible': visible,
        'order': order,
      };
}
