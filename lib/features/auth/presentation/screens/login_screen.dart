import 'package:flutter/material.dart';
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

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitLogin() async {
    final l10n = context.l10n;
    setState(() {
      _usernameError = null;
      _passwordError = null;
      _generalError = null;
    });

    final username = _usernameController.text.trim();
    final password = _passwordController.text.trim();

    bool hasValidation = false;
    if (username.isEmpty) {
      _usernameError = l10n.usernameRequired;
      hasValidation = true;
    }
    if (password.isEmpty) {
      _passwordError = l10n.passwordRequired;
      hasValidation = true;
    }

    if (hasValidation) {
      setState(() {});
      return;
    }

    FocusScope.of(context).unfocus();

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
        _generalError = FailureMessageMapper.map(
          context,
          UnknownFailure(debugMessage: e.toString()),
        );
      });
      return;
    }

    if (!mounted) return;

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
    final isLoading = authState is AuthAuthenticating;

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
                    const Center(child: MentholatumLogo(height: 40.0)),
                    const SizedBox(height: 56.0),
                    Text(
                      _tagline,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: RxTypography.fontInter,
                        fontSize: 12.0,
                        color: _LoginPalette.muted,
                      ),
                    ),
                    const SizedBox(height: 92.0),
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

  static const String _tagline = 'Your edge in every doctor visit';

  Widget _buildCard(
    BuildContext context,
    AppLocalizations l10n, {
    required bool isLoading,
    required String? sessionExpiredNotice,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18.0, 18.0, 18.0, 12.0),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(18.0),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0A3A6B).withValues(alpha: 0.10),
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
            'Welcome back',
            style: RxTypography.display(
              22.0,
              color: _LoginPalette.ink,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4.0),
          Text(
            'Sign in with the account Marketing created for you.',
            style: const TextStyle(
              fontFamily: RxTypography.fontInter,
              fontSize: 11.5,
              color: _LoginPalette.muted,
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
          _fieldLabel('Work email'),
          const SizedBox(height: 6.0),
          _V2Field(
            controller: _usernameController,
            hint: 'name@company.com',
            icon: LucideIcons.user,
            errorText: _usernameError,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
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
            hint: 'Your password',
            icon: LucideIcons.lock,
            errorText: _passwordError,
            obscure: true,
            textInputAction: TextInputAction.done,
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
                    const Icon(
                      LucideIcons.helpCircle,
                      size: 12.0,
                      color: _LoginPalette.muted,
                    ),
                    const SizedBox(width: 5.0),
                    Flexible(
                      child: Text(
                        'Forgot it? Ask your supervisor to reset it.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: RxTypography.fontInter,
                          fontSize: 11.0,
                          color: _LoginPalette.muted,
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
    style: const TextStyle(
      fontFamily: RxTypography.fontInter,
      fontSize: 11.5,
      fontWeight: FontWeight.w600,
      color: _LoginPalette.ink,
    ),
  );

  Widget _notice(String text, IconData icon) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10.0),
      decoration: BoxDecoration(
        color: const Color(0xFFFDE9EB),
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16.0, color: const Color(0xFFE62134)),
          const SizedBox(width: 8.0),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontFamily: RxTypography.fontInter,
                fontSize: 12.0,
                fontWeight: FontWeight.w500,
                color: Color(0xFFB3141F),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

abstract final class _LoginPalette {
  static const ink = Color(0xFF12263D);
  static const muted = Color(0xFF52677D);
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 46.0,
          padding: const EdgeInsets.symmetric(horizontal: 14.0),
          decoration: BoxDecoration(
            color: _LoginPalette.field,
            borderRadius: BorderRadius.circular(16.0),
            border: hasError
                ? Border.all(color: const Color(0xFFE62134), width: 1.0)
                : null,
          ),
          child: Row(
            children: [
              Icon(widget.icon, size: 16.0, color: const Color(0xFF1F5E9C)),
              const SizedBox(width: 10.0),
              Expanded(
                child: TextFormField(
                  controller: widget.controller,
                  obscureText: _hidden,
                  keyboardType: widget.keyboardType,
                  textInputAction: widget.textInputAction,
                  onChanged: widget.onChanged,
                  onFieldSubmitted: widget.onSubmitted,
                  style: const TextStyle(
                    fontFamily: RxTypography.fontInter,
                    fontSize: 13.0,
                    fontWeight: FontWeight.w500,
                    color: _LoginPalette.ink,
                  ),
                  decoration: InputDecoration(
                    isCollapsed: true,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    hintText: widget.hint,
                    hintStyle: const TextStyle(
                      fontFamily: RxTypography.fontInter,
                      fontSize: 12.5,
                      color: Color(0xFF859CB0),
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
                      color: const Color(0xFF859CB0),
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
              style: const TextStyle(
                fontFamily: RxTypography.fontInter,
                fontSize: 11.0,
                color: Color(0xFFE62134),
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
                        fontFamily: RxTypography.fontInter,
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
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 300,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    const Color(0xFFB4DAF5),
                    const Color(0xFFB4DAF5).withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            right: -90,
            top: 120,
            width: 300,
            height: 300,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFF8EDCEC).withValues(alpha: 0.95),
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
