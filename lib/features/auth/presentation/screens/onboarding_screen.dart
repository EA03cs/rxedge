import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../app/l10n/l10n.dart';
import '../../../../app/router/app_router.dart';
import '../../../../app/theme/theme.dart';
import '../../../../core/settings/app_settings_model.dart';
import '../../../../core/settings/app_settings_provider.dart';
import '../../../../core/widgets/widgets.dart';
import '../controllers/auth_controller.dart';

/// Onboarding Screen
///
/// Follows Design & UX Specifications:
/// - Swiss-minimalist layout, high visual hierarchy
/// - Clean, crisp Medical Interface Preview Cards (no abstract doodles or arbitrary icons)
/// - Dots indicator, Language switcher, Skip, and a primary Next / Get started button
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  int _slideCount = 1;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onSkip() {
    HapticFeedback.lightImpact();
    ref.read(authControllerProvider.notifier).completeOnboarding();
    context.go(AppRoutes.login);
  }

  void _onNext() {
    HapticFeedback.selectionClick();
    if (_currentPage < _slideCount - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
      );
    } else {
      _onSkip();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.rxColors;
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;

    // Slides come from the dashboard (AppSettings.content.onboarding.slides).
    // Until they are set (or while loading) a minimal brand intro is shown.
    final serverSlides =
        ref.watch(appSettingsProvider).valueOrNull?.onboardingSlides ?? const <OnboardingSlide>[];
    final slides = serverSlides.isNotEmpty
        ? serverSlides
            .map((e) => _OnboardingSlideData(
                  title: e.title,
                  description: e.body,
                  imageUrl: e.imageUrl,
                ))
            .toList()
        : [
            _OnboardingSlideData(
              title: l10n.onboardingTitle1,
              description: l10n.onboardingDesc1,
            ),
          ];
    final lastIndex = slides.length - 1;
    _slideCount = slides.length;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const MentholatumLogo(height: 24.0),
        actions: [
          // Skip Action
          TextButton(
            onPressed: _onSkip,
            child: Text(
              l10n.skip,
              style: textTheme.labelLarge?.copyWith(
                color: colors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: RxSpacing.s8),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: slides.length,
                onPageChanged: (index) {
                  HapticFeedback.selectionClick();
                  setState(() => _currentPage = index);
                },
                itemBuilder: (context, index) {
                  final slide = slides[index];
                  return Padding(
                    padding: const EdgeInsetsDirectional.symmetric(horizontal: RxSpacing.s24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (slide.imageUrl.isNotEmpty)
                          RxNetworkImage(
                            imageUrl: slide.imageUrl,
                            width: double.infinity,
                            height: 220.0,
                            fit: BoxFit.cover,
                            borderRadius: BorderRadius.circular(16.0),
                          )
                        else
                          const MentholatumLogo(height: 40.0),
                        const SizedBox(height: RxSpacing.s32),

                        // Title
                        Text(
                          slide.title,
                          textAlign: TextAlign.center,
                          style: textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: colors.textPrimary,
                            letterSpacing: -0.3,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: RxSpacing.s12),

                        // Description
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 340.0),
                          child: Text(
                            slide.description,
                            textAlign: TextAlign.center,
                            style: textTheme.bodyMedium?.copyWith(
                              color: colors.textSecondary,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Bottom Action Area: Indicator + Next/Get Started Button
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                RxSpacing.s24,
                RxSpacing.s16,
                RxSpacing.s24,
                RxSpacing.s24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Minimalist Pill Dots Indicator
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(slides.length, (index) {
                      final isActive = index == _currentPage;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOut,
                        margin: const EdgeInsetsDirectional.symmetric(horizontal: RxSpacing.s4),
                        width: isActive ? 24.0 : 8.0,
                        height: 6.0,
                        decoration: BoxDecoration(
                          color: isActive ? colors.brandRed : colors.border,
                          borderRadius: BorderRadius.circular(3.0),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: RxSpacing.s20),

                  // Primary Next / Get Started Action
                  AppButton(
                    text: _currentPage >= lastIndex ? l10n.getStarted : l10n.next,
                    variant: AppButtonVariant.primary,
                    trailingIcon: _currentPage >= lastIndex ? LucideIcons.check : context.arrowForward,
                    onPressed: _onNext,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingSlideData {
  final String title;
  final String description;
  final String imageUrl;

  const _OnboardingSlideData({
    required this.title,
    required this.description,
    this.imageUrl = '',
  });
}
