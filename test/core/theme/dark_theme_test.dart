import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rxedge/core/localization/app_locale_provider.dart';
import 'package:rxedge/core/storage/storage_initializer.dart';
import 'package:rxedge/core/theme/theme.dart';
import 'package:rxedge/core/widgets/rx_backdrop.dart';

void main() {
  group('RxColors.dark (Figma v2 dark frames)', () {
    test('is a real dark palette, not mirrored light', () {
      expect(RxColors.dark.background, isNot(RxColors.light.background));
      expect(RxColors.dark.surface, isNot(RxColors.light.surface));
      expect(RxColors.dark.textPrimary, isNot(RxColors.light.textPrimary));
    });

    test('matches sampled Figma values', () {
      expect(RxColors.dark.background, const Color(0xFF0F1B2A));
      expect(RxColors.dark.surface, const Color(0xFF172A3F));
      expect(RxColors.dark.textPrimary, const Color(0xFFEAF2FA));
      expect(RxColors.dark.textTertiary, const Color(0xFF6E8196));
      expect(RxColors.dark.primary, const Color(0xFF1272C4));
      expect(RxColors.dark.success, const Color(0xFF2FAE85));
      expect(RxColors.dark.error, const Color(0xFFE84048));
    });

    test('contains no yellow/amber', () {
      for (final c in [
        RxColors.dark.accent,
        RxColors.dark.warning,
        RxColors.dark.brandRed,
      ]) {
        // Reds have R >> G; yellow/amber would have high R and high G.
        expect(c.r, greaterThan(c.g * 1.5));
      }
    });
  });

  group('RxTheme.dark()', () {
    test('builds a dark ThemeData wired to RxColors.dark', () {
      final theme = RxTheme.dark();
      expect(theme.brightness, Brightness.dark);
      expect(theme.scaffoldBackgroundColor, RxColors.dark.background);
      expect(theme.cardColor, RxColors.dark.surface);
      expect(theme.dividerColor, RxColors.dark.border);
      expect(theme.extension<RxColors>(), same(RxColors.dark));
      expect(theme.colorScheme.onPrimary, Colors.white);
    });
  });

  group('RxBackdrop', () {
    test('keeps the light gradient as the static default', () {
      expect(RxBackdrop.gradient, RxBackdrop.lightGradient);
      expect(RxBackdrop.darkGradient, isNot(RxBackdrop.lightGradient));
    });
  });

  group('StorageInitializer theme mode persistence', () {
    // Hive isn't initialized in unit tests, so reads fall back to Light.
    test('readInitialThemeMode falls back to Light when storage is unavailable', () {
      expect(
        StorageInitializer.readInitialThemeMode(),
        ThemeMode.light,
      );
      expect(
        StorageInitializer.readInitialThemeMode(fallback: ThemeMode.system),
        ThemeMode.system,
      );
    });

    test('themeModeProvider defaults to ThemeMode.light', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      expect(container.read(themeModeProvider), ThemeMode.light);
    });
  });
}
