import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/widgets/v2_sky_background.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../app/l10n/l10n.dart';
import '../../../../app/router/app_router.dart';
import '../../../../app/theme/theme.dart';
import '../../../../core/error/failure_message_mapper.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/widgets/widgets.dart';
import '../controllers/auth_controller.dart';

/// Corporate Login Screen for Medical Representatives
///
/// Follows Design & UX Specifications:
/// "3. Login: username + password only, show/hide toggle, inline field errors,
/// a primary 'Sign in' button with loading state, and a quiet note 'Accounts are provided by your company'.
/// 'Forgot password?' opens a simple screen telling the MR to contact the marketing team.
/// Keep-me-signed-in via secure storage. Optional biometric unlock prompt after first login."
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  String? _usernameError;
  String? _passwordError;
  String? _generalError;
  bool _keepSignedIn = true;

  /// Local re-entry guard: the provider state flips to [AuthAuthenticating] on
  /// the next frame, which leaves a window where a fast double tap could send
  /// the same sign-in twice.
  bool _isSubmitting = false;

  /// Bounds that match the backend contract, so an oversized paste is stopped
  /// with a plain message instead of a server round trip.
  static const int _maxUsernameLength = 254;
  static const int _maxPasswordLength = 128;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitLogin() async {
    if (_isSubmitting) return;
    final l10n = context.l10n;
    setState(() {
      _usernameError = null;
      _passwordError = null;
      _generalError = null;
    });

    final username = _usernameController.text.trim();
    // The password is sent exactly as typed: trimming it would silently change
    // a valid password and fail the sign-in for no visible reason.
    final password = _passwordController.text;

    bool hasValidation = false;
    if (username.isEmpty) {
      _usernameError = l10n.usernameRequired;
      hasValidation = true;
    } else if (username.length > _maxUsernameLength) {
      _usernameError =
          'This email is too long. Use $_maxUsernameLength characters or fewer.';
      hasValidation = true;
    }
    if (password.isEmpty) {
      _passwordError = l10n.passwordRequired;
      hasValidation = true;
    } else if (password.length > _maxPasswordLength) {
      _passwordError =
          'This password is too long. Use $_maxPasswordLength characters or fewer.';
      hasValidation = true;
    }

    if (hasValidation) {
      setState(() {});
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isSubmitting = true);

    final Failure? failure;
    try {
      failure = await ref
          .read(authControllerProvider.notifier)
          .login(
            username: username,
            password: password,
            keepSignedIn: _keepSignedIn,
          );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _generalError = FailureMessageMapper.map(
          context,
          UnknownFailure(debugMessage: e.toString()),
        );
      });
      return;
    }

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    final resolvedFailure = failure;
    if (resolvedFailure != null) {
      setState(() {
        if (resolvedFailure is ValidationFailure) {
          _applyValidationFailure(l10n, resolvedFailure);
        } else if (resolvedFailure is UnauthorizedFailure) {
          _generalError = l10n.invalidCredentials;
        } else {
          _generalError = FailureMessageMapper.map(context, resolvedFailure);
        }
      });
    }
  }

  void _applyValidationFailure(
    AppLocalizations l10n,
    ValidationFailure failure,
  ) {
    final fields = failure.fieldErrors;
    final directUser = fields['username'] ?? fields['email'];
    final directPass = fields['password'];

    if (directUser != null) {
      _usernameError = FailureMessageMapper.localizeValidationCode(
        l10n,
        directUser,
      );
    }
    if (directPass != null) {
      _passwordError = FailureMessageMapper.localizeValidationCode(
        l10n,
        directPass,
      );
    }

    // Backend Joi middleware returns errors as a flat list (e.g. `field_0: VALIDATION_EMAIL_INVALID`).
    for (final entry in fields.entries) {
      final raw = entry.value;
      final upper = raw.toUpperCase();
      if (_usernameError == null &&
          (upper.contains('EMAIL') || upper.contains('USERNAME'))) {
        _usernameError = FailureMessageMapper.localizeValidationCode(l10n, raw);
      } else if (_passwordError == null && upper.contains('PASSWORD')) {
        _passwordError = FailureMessageMapper.localizeValidationCode(l10n, raw);
      }
    }

    if (_usernameError == null && _passwordError == null) {
      _generalError = FailureMessageMapper.map(context, failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final authState = ref.watch(authControllerProvider);
    final isLoading = authState is AuthAuthenticating || _isSubmitting;

    // Listen for state change to authenticated and navigate directly to home
    ref.listen<AuthState>(authControllerProvider, (previous, next) {
      if (!mounted) return;
      if (next is AuthAuthenticated) {
        context.go(AppRoutes.home);
      }
    });

    String? sessionExpiredNotice;
    if (authState is AuthUnauthenticated && authState.sessionMessage != null) {
      sessionExpiredNotice = authState.sessionMessage == 'session_expired'
          ? l10n.sessionExpiredNotice
          : authState.sessionMessage;
    }

    return RxBackdrop(
      child: Stack(
        children: [
          const Positioned.fill(child: _LoginHeroGlow()),
          Scaffold(
            backgroundColor: Colors.transparent,
            resizeToAvoidBottomInset: true,
            body: SafeArea(
              bottom: false,
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    const SizedBox(height: 14.0),
                    _buildBrandLockup(context, l10n),
                    const SizedBox(height: 150.0),
                    _buildCard(
                      context,
                      l10n,
                      isLoading: isLoading,
                      sessionExpiredNotice: sessionExpiredNotice,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Logo and tagline as one unit: logo, hairline divider, bold tagline.
  Widget _buildBrandLockup(BuildContext context, AppLocalizations l10n) {
    final colors = context.rxColors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: IntrinsicHeight(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              MentholatumLogo(
                height: 36.0,
                light: Theme.of(context).brightness == Brightness.dark,
              ),
              Container(
                width: 1.0,
                margin: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 4.0),
                color: colors.textTertiary.withValues(alpha: 0.5),
              ),
              Flexible(
                child: Text(
                  l10n.loginTagline,
                  textAlign: TextAlign.start,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontSize: 13.0,
                    height: 1.25,
                    fontWeight: FontWeight.w600,
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCard(
    BuildContext context,
    AppLocalizations l10n, {
    required bool isLoading,
    required String? sessionExpiredNotice,
  }) {
    final colors = context.rxColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18.0, 18.0, 18.0, 12.0),
      decoration: BoxDecoration(
        color: isDark
            ? colors.surface
            : Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(18.0),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.28)
                : const Color(0xFF0A3A6B).withValues(alpha: 0.10),
            blurRadius: 30.0,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l10n.loginWelcomeBack,
            style: RxTypography.display(
              22.0,
              color: colors.textPrimary,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4.0),
          Text(
            l10n.loginSubtitleV2,
            style: TextStyle(
              fontSize: 11.5,
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 12.0),
          if (sessionExpiredNotice != null) ...[
            _notice(sessionExpiredNotice, LucideIcons.alertTriangle),
            const SizedBox(height: 12.0),
          ],
          if (_generalError != null) ...[
            _notice(_generalError!, LucideIcons.alertCircle),
            const SizedBox(height: 12.0),
          ],
          _fieldLabel(l10n.loginWorkEmail),
          const SizedBox(height: 6.0),
          _V2Field(
            controller: _usernameController,
            hint: l10n.loginEmailHint,
            icon: LucideIcons.user,
            errorText: _usernameError,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            maxLength: _maxUsernameLength,
            onChanged: (_) {
              if (_usernameError != null || _generalError != null) {
                setState(() {
                  _usernameError = null;
                  _generalError = null;
                });
              }
            },
          ),
          const SizedBox(height: 10.0),
          _fieldLabel(l10n.passwordLabel),
          const SizedBox(height: 6.0),
          _V2Field(
            controller: _passwordController,
            hint: l10n.loginPasswordHintV2,
            icon: LucideIcons.lock,
            errorText: _passwordError,
            obscure: true,
            textInputAction: TextInputAction.done,
            maxLength: _maxPasswordLength,
            onSubmitted: (_) => _submitLogin(),
            onChanged: (_) {
              if (_passwordError != null || _generalError != null) {
                setState(() {
                  _passwordError = null;
                  _generalError = null;
                });
              }
            },
          ),
          const SizedBox(height: 14.0),
          _SignInButton(
            label: l10n.signIn,
            isLoading: isLoading,
            onPressed: isLoading ? null : _submitLogin,
          ),
          const SizedBox(height: 10.0),
          Center(
            child: InkWell(
              onTap: () => context.push(AppRoutes.forgotPassword),
              borderRadius: BorderRadius.circular(8.0),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8.0,
                  vertical: 6.0,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      LucideIcons.helpCircle,
                      size: 12.0,
                      color: context.rxColors.textSecondary,
                    ),
                    const SizedBox(width: 5.0),
                    Flexible(
                      child: Text(
                        l10n.loginForgotV2,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11.0,
                          color: context.rxColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fieldLabel(String text) => Text(
    text,
    style: TextStyle(
      fontSize: 11.5,
      fontWeight: FontWeight.w600,
      color: context.rxColors.textPrimary,
    ),
  );

  Widget _notice(String text, IconData icon) {
    final colors = context.rxColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10.0),
      decoration: BoxDecoration(
        color: colors.errorSoft,
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16.0, color: colors.error),
          const SizedBox(width: 8.0),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12.0,
                fontWeight: FontWeight.w500,
                color: isDark ? colors.error : const Color(0xFFB3141F),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

abstract final class _LoginPalette {
  static const field = Color(0xFFEAF3FB);
}

class _V2Field extends StatefulWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final String? errorText;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final int? maxLength;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  const _V2Field({
    required this.controller,
    required this.hint,
    required this.icon,
    this.errorText,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction,
    this.maxLength,
    this.onChanged,
    this.onSubmitted,
  });

  @override
  State<_V2Field> createState() => _V2FieldState();
}

class _V2FieldState extends State<_V2Field> {
  late bool _hidden = widget.obscure;

  @override
  Widget build(BuildContext context) {
    final hasError = widget.errorText != null;
    final colors = context.rxColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 46.0,
          padding: const EdgeInsets.symmetric(horizontal: 14.0),
          decoration: BoxDecoration(
            color: isDark ? colors.surface : _LoginPalette.field,
            borderRadius: BorderRadius.circular(16.0),
            border: hasError
                ? Border.all(color: colors.error, width: 1.0)
                : (isDark ? Border.all(color: colors.border, width: 1.0) : null),
          ),
          child: Row(
            children: [
              Icon(
                widget.icon,
                size: 16.0,
                color: isDark ? colors.primary : const Color(0xFF1F5E9C),
              ),
              const SizedBox(width: 10.0),
              Expanded(
                child: TextFormField(
                  controller: widget.controller,
                  obscureText: _hidden,
                  keyboardType: widget.keyboardType,
                  textInputAction: widget.textInputAction,
                  inputFormatters: widget.maxLength == null
                      ? null
                      : <TextInputFormatter>[
                          LengthLimitingTextInputFormatter(widget.maxLength),
                        ],
                  onChanged: widget.onChanged,
                  onFieldSubmitted: widget.onSubmitted,
                  style: TextStyle(
                    fontSize: 13.0,
                    fontWeight: FontWeight.w500,
                    color: colors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    isCollapsed: true,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    hintText: widget.hint,
                    hintStyle: TextStyle(
                      fontSize: 12.5,
                      color: colors.textTertiary,
                    ),
                  ),
                ),
              ),
              if (widget.obscure)
                GestureDetector(
                  onTap: () => setState(() => _hidden = !_hidden),
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 8.0),
                    child: Icon(
                      _hidden ? LucideIcons.eyeOff : LucideIcons.eye,
                      size: 15.0,
                      color: colors.textTertiary,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(top: 4.0, left: 4.0),
            child: Text(
              widget.errorText!,
              style: TextStyle(
                fontSize: 11.0,
                color: colors.error,
              ),
            ),
          ),
      ],
    );
  }
}

class _SignInButton extends StatelessWidget {
  final String label;
  final bool isLoading;
  final VoidCallback? onPressed;

  const _SignInButton({
    required this.label,
    required this.isLoading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onPressed,
        child: Container(
          height: 40.0,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16.0),
            gradient: const LinearGradient(
              colors: [Color(0xFF1E7FD0), Color(0xFF0A5AA8)],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0A5AA8).withValues(alpha: 0.28),
                blurRadius: 14.0,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: isLoading
              ? const SizedBox(
                  width: 18.0,
                  height: 18.0,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.0,
                    color: Colors.white,
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 6.0),
                    const Icon(
                      LucideIcons.chevronRight,
                      size: 14.0,
                      color: Colors.white,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Blue hero wash with the cyan glow on the right, as in the v2 login frame.
class _LoginHeroGlow extends StatelessWidget {
  const _LoginHeroGlow();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: [
          const Positioned.fill(child: V2SkyBackground()),
          Positioned(
            right: -110,
            top: 62,
            width: 300,
            height: 300,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [
                    // Cyan hero glow; softened on the dark navy canvas.
                    const Color(0xFF8EDCEC).withValues(
                      alpha: Theme.of(context).brightness == Brightness.dark
                          ? 0.18
                          : 1.0,
                    ),
                    const Color(0xFF8EDCEC).withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
