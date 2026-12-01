/// Domain and Data Model for Centralized App Settings (`GET /app-settings`).
class AppSettings {
  final bool translationsEnabled;
  final String defaultLanguage;
  final List<String> supportedLanguages;
  final DateTime? updatedAt;

  /// Admin-editable content (`content` JSON): contact marketing, onboarding.
  final Map<String, dynamic> content;

  const AppSettings({
    this.translationsEnabled = false,
    this.defaultLanguage = 'en',
    this.supportedLanguages = const ['en'],
    this.updatedAt,
    this.content = const {},
  });

  /// Contact Marketing details set from the dashboard (empty strings if unset).
  ContactMarketing get contactMarketing {
    final raw = content['contactMarketing'];
    final map = raw is Map ? Map<String, dynamic>.from(raw) : const <String, dynamic>{};
    return ContactMarketing(
      email: map['email']?.toString().trim() ?? '',
      phone: map['phone']?.toString().trim() ?? '',
    );
  }

  /// Onboarding slides set from the dashboard (empty list if unset).
  List<OnboardingSlide> get onboardingSlides {
    final raw = content['onboarding'];
    final slides = raw is Map ? raw['slides'] : null;
    if (slides is! List) return const [];
    return slides
        .whereType<Map<dynamic, dynamic>>()
        .map((e) => OnboardingSlide(
              title: e['title']?.toString().trim() ?? '',
              body: e['body']?.toString().trim() ?? '',
              imageUrl: e['imageUrl']?.toString().trim() ?? '',
            ))
        .where((s) => s.title.isNotEmpty || s.body.isNotEmpty)
        .toList();
  }

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final list = json['supportedLanguages'] as List<dynamic>?;
    return AppSettings(
      translationsEnabled: json['translationsEnabled'] as bool? ?? false,
      defaultLanguage: json['defaultLanguage']?.toString() ?? 'en',
      supportedLanguages: list != null
          ? list.map((e) => e.toString()).toList()
          : const ['en'],
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())
          : null,
      content: json['content'] is Map
          ? Map<String, dynamic>.from(json['content'] as Map)
          : const {},
    );
  }

  Map<String, dynamic> toJson() => {
        'translationsEnabled': translationsEnabled,
        'defaultLanguage': defaultLanguage,
        'supportedLanguages': supportedLanguages,
        if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
      };
}

class ContactMarketing {
  final String email;
  final String phone;
  const ContactMarketing({this.email = '', this.phone = ''});
  bool get isEmpty => email.isEmpty && phone.isEmpty;
}

class OnboardingSlide {
  final String title;
  final String body;
  final String imageUrl;
  const OnboardingSlide({this.title = '', this.body = '', this.imageUrl = ''});
}
