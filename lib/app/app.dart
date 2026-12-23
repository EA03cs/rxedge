import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/services/connectivity_service.dart';
import '../core/services/socket_service.dart';
import '../core/services/sync_service.dart';
import '../core/storage/local_cache_service.dart';
import '../core/storage/storage_initializer.dart';
import '../features/auth/presentation/controllers/auth_controller.dart';
import '../features/challenges/data/repositories/challenges_repository_impl.dart';
import '../features/challenges/presentation/controllers/challenges_controller.dart';
import '../features/feedback/data/repositories/feedback_repository_impl.dart';
import '../features/feedback/presentation/controllers/feedback_controller.dart';
import '../features/home/data/repositories/home_repository_impl.dart';
import '../features/home/presentation/controllers/home_controller.dart';
import '../features/home/presentation/open_tracking.dart';
import '../features/library/presentation/controllers/pdf_positions.dart';
import '../features/learn/data/repositories/learn_repository_impl.dart';
import '../features/learn/presentation/controllers/learn_controller.dart';
import '../features/library/data/repositories/library_repository_impl.dart';
import '../features/library/presentation/controllers/library_controller.dart';
import '../features/notifications/data/repositories/notifications_repository_impl.dart';
import '../features/notifications/presentation/controllers/notifications_controller.dart';
import '../features/profile/data/repositories/profile_repository_impl.dart';
import '../features/profile/presentation/controllers/profile_controller.dart';
import '../features/search/data/repositories/search_repository_impl.dart';
import 'l10n/l10n.dart';
import 'router/app_router.dart';
import 'theme/theme.dart';

/// RxEdge Root Application
class RxEdgeApp extends ConsumerWidget {
  const RxEdgeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    void flushAccountQueue(String owner) {
      ref.read(pdfPositionsProvider).flush();
      ref.read(syncServiceProvider).flushQueue().then((count) {
        if (!context.mounted ||
            count == 0 ||
            ref.read(activeAccountIdProvider) != owner) {
          return;
        }
        ref.read(localCacheServiceProvider).remove('feedback_submissions');
        ref.invalidate(feedbackRepositoryProvider);
        ref.invalidate(feedbackListControllerProvider);
        ref.invalidate(challengesControllerProvider);
        ref.invalidate(learnControllerProvider);
      });
    }

    ref.listen<AuthState>(authControllerProvider, (previous, next) {
      if (next is AuthAuthenticated) {
        ref.read(socketServiceProvider).connectIfAuthenticated();
        if (previous is! AuthAuthenticated ||
            previous.user.id != next.user.id) {
          Future.microtask(() {
            if (context.mounted &&
                ref.read(activeAccountIdProvider) == next.user.id) {
              flushAccountQueue(next.user.id);
            }
          });
        }
      } else if (next is AuthUnauthenticated) {
        ref.read(socketServiceProvider).disconnect();
      }
    });

    ref.listen<Locale>(localeProvider, (previous, next) {
      if (previous == null || previous.languageCode == next.languageCode) {
        return;
      }
      StorageInitializer.writePreference(
        StorageInitializer.prefLocaleKey,
        next.languageCode,
      );
      ref.read(localCacheServiceProvider).clear();

      if (ref.read(authControllerProvider) is AuthAuthenticated) {
        // 1. Invalidate repositories to destroy in-memory cached language entities
        ref.invalidate(homeRepositoryProvider);
        ref.invalidate(learnRepositoryProvider);
        ref.invalidate(libraryRepositoryProvider);
        ref.invalidate(challengesRepositoryProvider);
        ref.invalidate(feedbackRepositoryProvider);
        ref.invalidate(notificationsRepositoryProvider);
        ref.invalidate(profileRepositoryProvider);
        ref.invalidate(searchRepositoryProvider);

        // 2. Invalidate controllers so they re-fetch immediately in the new language
        ref.invalidate(homeControllerProvider);
        ref.invalidate(learnControllerProvider);
        ref.invalidate(libraryControllerProvider);
        ref.invalidate(challengesControllerProvider);
        ref.invalidate(feedbackListControllerProvider);
        ref.invalidate(notificationsControllerProvider);
        ref.invalidate(profileControllerProvider);
      }
    });

    ref.listen<ThemeMode>(themeModeProvider, (previous, next) {
      if (previous == next) return;
      final value = switch (next) {
        ThemeMode.system => 'system',
        ThemeMode.dark => 'dark',
        ThemeMode.light => 'light',
      };
      StorageInitializer.writePreference(
        StorageInitializer.prefThemeModeKey,
        value,
      );
    });

    ref.listen<AsyncValue<bool>>(isOnlineStreamProvider, (previous, next) {
      final becameOnline =
          previous?.valueOrNull == false && next.valueOrNull == true;
      final owner = ref.read(activeAccountIdProvider);
      if (becameOnline && owner != null) {
        ref.read(learningLocationProvider.notifier).sync();
        flushAccountQueue(owner);
      }
    });

    return MaterialApp.router(
      title: 'RxEdge',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      locale: const Locale('en'),
      themeMode: ref.watch(themeModeProvider),
      theme: RxTheme.light(),
      darkTheme: RxTheme.dark(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: const [Locale('en')],
    );
  }
}
