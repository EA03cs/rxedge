import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../services/logger_service.dart';

/// Initializes persistent Hive boxes used across caching, offline queues,
/// and user preferences (locale, theme mode).
///
/// Safe to call once on app startup; storage services automatically fall back
/// to in-memory structures in pure unit tests where Hive isn't initialized.
abstract final class StorageInitializer {
  static const String cacheBoxName = 'rxedge_cache';
  static const String offlineQueueBoxName = 'rxedge_offline_queue';
  static const String preferencesBoxName = 'rxedge_preferences';

  static const String prefLocaleKey = 'locale_code';
  static const String prefThemeModeKey = 'theme_mode';

  static bool _initialized = false;

  static Future<void> init() async {
    if (_initialized) return;
    try {
      await Hive.initFlutter();
      await Future.wait([
        Hive.openBox<String>(cacheBoxName),
        Hive.openBox<String>(offlineQueueBoxName),
        Hive.openBox<String>(preferencesBoxName),
      ]);
      final prefBox = Hive.box<String>(preferencesBoxName);
      final cacheVersion = prefBox.get('cache_version');
      if (cacheVersion != 'v10_default_light_theme') {
        await Hive.box<String>(cacheBoxName).clear();
        await prefBox.put('cache_version', 'v10_default_light_theme');
        await prefBox.put(prefLocaleKey, 'en');
        final currentTheme = prefBox.get(prefThemeModeKey);
        if (currentTheme == null || currentTheme == 'system') {
          await prefBox.put(prefThemeModeKey, 'light');
        }
        AppLogger.i('Stale cache cleared, default language set to EN and default theme to Light', tag: 'Storage');
      }
      _initialized = true;
      AppLogger.i('Hive storage boxes initialized', tag: 'Storage');
    } catch (e, st) {
      AppLogger.w(
        'Hive initialization skipped or failed; falling back to memory',
        tag: 'Storage',
        error: e,
        stackTrace: st,
      );
    }
  }

  static String? readPreference(String key) {
    if (!Hive.isBoxOpen(preferencesBoxName)) return null;
    return Hive.box<String>(preferencesBoxName).get(key);
  }

  static Future<void> writePreference(String key, String value) async {
    if (!Hive.isBoxOpen(preferencesBoxName)) return;
    await Hive.box<String>(preferencesBoxName).put(key, value);
  }

  static String readInitialLocaleCode({String fallback = 'en'}) {
    // English only.
    return 'en';
  }

  static ThemeMode readInitialThemeMode({ThemeMode fallback = ThemeMode.light}) {
    final stored = readPreference(prefThemeModeKey);
    switch (stored) {
      case 'system':
        return ThemeMode.system;
      case 'dark':
        return ThemeMode.dark;
      case 'light':
        return ThemeMode.light;
      default:
        return fallback;
    }
  }
}
