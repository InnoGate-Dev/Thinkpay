import 'dart:async';

import 'package:DayOne/core/repository/userRepo.dart';
import 'package:DayOne/providers/profile_sync.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:DayOne/core/errors/exceptions.dart';
import 'package:DayOne/ui/component/google_auth_button.dart';
import 'package:DayOne/services/notification_service.dart';

// ── Palette (unchanged) ──────────────────────────────────────────────────────
class _C {
  _C._();
  static const pageTop = Color(0xFFEEEEF2);
  static const pageBottom = Color(0xFFFFFFFF);
  static const ink = Color(0xFF16130F);
  static const muted = Color(0xFF6E625A);
  static const orange = Color(0xFFE4631A);
  static const border = Color(0xFFE4E0D8);
}

class Login extends StatefulWidget {
  const Login({super.key});

  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passwordFocus = FocusNode();

  bool _isLoading = false;
  bool _obscurePassword = true;

  /// Inline error shown above the form. Unlike a SnackBar it can't be hidden
  /// behind the keyboard and it stays until the user starts fixing things.
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _showError(String message) {
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    setState(() => _error = message);
  }

  void _clearError() {
    if (_error != null) setState(() => _error = null);
  }

  /// Fetches the saved profile preferences and ends the sign-in afterwards.
  ///
  /// The auth response carries the identity but not `profile_config`, so the
  /// appearance and currency the user picked are only known after this call —
  /// and doing it here means the first screen after login already renders in
  /// the right theme with the right currency symbol.
  Future<void> _enterApp(bool deletionCancelled) async {
    await ProfileSync.ensureLoaded(force: true);
    if (!mounted) return;
    _announceRestoredAccount(deletionCancelled);
    Navigator.pushNamedAndRemoveUntil(context, '/home', (_) => false);
  }

  /// Tells the user their account is back when this sign-in landed inside the
  /// 30-day deletion window: the backend reactivated the profile instead of
  /// letting the scheduled scrub go ahead.
  void _announceRestoredAccount(bool deletionCancelled) {
    if (!deletionCancelled) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Welcome back — your scheduled deletion was cancelled and your '
                'profile is active again.',
          ),
          duration: Duration(seconds: 6),
        ),
      );
  }

  Future<void> _handleEmailLogin() async {
    if (_isLoading) return;
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final response = await UserRepository().login(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      // Login succeeded if we received a non-empty token.
      // Token is already persisted inside UserRepository.login via TokenStorage.
      debugPrint('LOGIN: ok user=${response.user?.name}');
      if (!mounted) return;
      if (response.token.isNotEmpty) {
        // Lets the OS offer to save the credentials.
        TextInput.finishAutofillContext();
        unawaited(NotificationService().configureDailyTransactionReminder());
        await _enterApp(response.deletionCancelled);
      } else {
        _showError('Sign-in failed. Please try again.');
      }
    } on ApiException catch (e) {
      debugPrint('LOGIN API ERROR: $e');
      _showError(e.message);
    } catch (e, st) {
      debugPrint('LOGIN ERROR: $e\n$st');
      _showError('Sign-in failed: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Signs the user in with Google.
  ///
  /// Flow:
  ///   1. Trigger the Google account chooser via [GoogleSignIn.instance.authenticate].
  ///   2. Exchange the Google credentials with Firebase to obtain a Firebase
  ///      [User], whose [uid] is the stable `google_provider_id` we send to
  ///      the backend. This ensures the same backend user is matched even when
  ///      the account also has an email/password auth provider linked to it.
  ///   3. Call [UserRepository.googleSignIn] with the Firebase UID, email and
  ///      display name so the backend can create-or-link the account.
  Future<void> _handleGoogleLogin() async {
    if (_isLoading) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      // Step 1 – Google account chooser.
      final GoogleSignInAccount googleUser =
      await GoogleSignIn.instance.authenticate();

      // Step 2 – Exchange for a Firebase credential and sign into Firebase.
      final GoogleSignInAuthentication googleAuth = googleUser.authentication;

      final OAuthCredential credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );

      final UserCredential firebaseCredential =
      await FirebaseAuth.instance.signInWithCredential(credential);

      final User? firebaseUser = firebaseCredential.user;
      if (firebaseUser == null) {
        throw Exception('Firebase sign-in returned no user.');
      }
      final String googleProviderId = firebaseUser.uid;
      final String email = firebaseUser.email ?? googleUser.email;
      final String name =
          firebaseUser.displayName ?? googleUser.displayName ?? '';

      if (!mounted) return;
      final response = await UserRepository().googleSignIn(
        googleProviderId: googleProviderId,
        email: email,
        name: name,
      );

      if (!mounted) return;

      if (response.token.isNotEmpty) {
        unawaited(NotificationService().configureDailyTransactionReminder());
        await _enterApp(response.deletionCancelled);
      } else {
        _showError('Sign-in failed. Please try again.');
      }
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        // User cancelled the picker — nothing to do.
        return;
      }
      _showError('Sign-in failed: ${e.description ?? e.code.name}');
    } on ApiException catch (e) {
      _showError(e.message);
    } catch (e) {
      _showError('Sign-in failed: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: _C.pageBottom,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: _C.pageBottom,
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_C.pageTop, _C.pageBottom],
              stops: [0, .62],
            ),
          ),
          child: SafeArea(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => FocusScope.of(context).unfocus(),
              child: CustomScrollView(
                keyboardDismissBehavior:
                ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 24),

                          // ── Header ───────────────────────────────────────
                          Container(
                            width: 56,
                            height: 56,
                            decoration: const BoxDecoration(
                              color: _C.orange,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.account_balance_wallet_rounded,
                              color: Colors.white,
                              size: 26,
                            ),
                          ),
                          const SizedBox(height: 22),
                          const Text(
                            'Welcome back',
                            style: TextStyle(
                              fontFamily: 'FiraSans',
                              fontSize: 32,
                              height: 1.1,
                              color: _C.ink,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -.8,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Sign in to pick up where you left off.',
                            style: TextStyle(
                              fontFamily: 'FiraSans',
                              fontSize: 15,
                              height: 1.5,
                              color: _C.muted,
                            ),
                          ),
                          const SizedBox(height: 28),

                          // ── Inline error ─────────────────────────────────
                          AnimatedSize(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            alignment: Alignment.topCenter,
                            child: _error == null
                                ? const SizedBox(width: double.infinity)
                                : Padding(
                              padding: const EdgeInsets.only(bottom: 18),
                              child: _ErrorBanner(message: _error!),
                            ),
                          ),

                          // ── Form ─────────────────────────────────────────
                          Form(
                            key: _formKey,
                            autovalidateMode:
                            AutovalidateMode.onUserInteraction,
                            child: AutofillGroup(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _Field(
                                    label: 'Email address',
                                    hint: 'you@example.com',
                                    icon: Icons.email_outlined,
                                    controller: _emailController,
                                    enabled: !_isLoading,
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.next,
                                    autofillHints: const [AutofillHints.email],
                                    onChanged: (_) => _clearError(),
                                    onSubmitted: (_) =>
                                        _passwordFocus.requestFocus(),
                                    validator: (value) {
                                      final v = value?.trim() ?? '';
                                      if (v.isEmpty) {
                                        return 'Enter your email address';
                                      }
                                      if (!RegExp(
                                        r'^[\w\-.+]+@([\w\-]+\.)+[\w\-]{2,}$',
                                      ).hasMatch(v)) {
                                        return 'Enter a valid email address';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 18),
                                  _Field(
                                    label: 'Password',
                                    hint: 'Enter your password',
                                    icon: Icons.lock_outline_rounded,
                                    controller: _passwordController,
                                    focusNode: _passwordFocus,
                                    enabled: !_isLoading,
                                    obscureText: _obscurePassword,
                                    textInputAction: TextInputAction.done,
                                    autofillHints: const [
                                      AutofillHints.password,
                                    ],
                                    onChanged: (_) => _clearError(),
                                    onSubmitted: (_) => _handleEmailLogin(),
                                    suffix: IconButton(
                                      tooltip: _obscurePassword
                                          ? 'Show password'
                                          : 'Hide password',
                                      onPressed: () => setState(
                                            () => _obscurePassword =
                                        !_obscurePassword,
                                      ),
                                      icon: Icon(
                                        _obscurePassword
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                        color: _C.muted,
                                        size: 20,
                                      ),
                                    ),
                                    // Only require input here; the server is
                                    // the source of truth for credentials.
                                    validator: (value) =>
                                    (value == null || value.isEmpty)
                                        ? 'Enter your password'
                                        : null,
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // ── Forgot password ──────────────────────────────
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: _isLoading
                                  ? null
                                  : () => Navigator.pushNamed(
                                  context, '/forgetpass'),
                              style: TextButton.styleFrom(
                                foregroundColor: _C.orange,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 10,
                                ),
                                minimumSize: const Size(0, 44),
                                tapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text(
                                'Forgot password?',
                                style: TextStyle(
                                  fontFamily: 'FiraSans',
                                  fontSize: 13,
                                  color: _C.orange,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),

                          // ── Primary action ───────────────────────────────
                          SizedBox(
                            width: double.infinity,
                            height: 58,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _handleEmailLogin,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _C.orange,
                                foregroundColor: Colors.white,
                                disabledBackgroundColor:
                                _C.orange.withValues(alpha: 0.6),
                                disabledForegroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(32),
                                ),
                              ),
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 200),
                                child: _isLoading
                                    ? const SizedBox(
                                  key: ValueKey('loading'),
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Colors.white,
                                  ),
                                )
                                    : const Text(
                                  'Sign in',
                                  key: ValueKey('label'),
                                  style: TextStyle(
                                    fontFamily: 'FiraSans',
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 26),

                          // ── Divider ──────────────────────────────────────
                          const Row(
                            children: [
                              Expanded(
                                child: Divider(
                                  thickness: 1,
                                  height: 1,
                                  color: _C.border,
                                ),
                              ),
                              Padding(
                                padding: EdgeInsets.symmetric(horizontal: 16),
                                child: Text(
                                  'or',
                                  style: TextStyle(
                                    fontFamily: 'FiraSans',
                                    fontSize: 13,
                                    color: _C.muted,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Divider(
                                  thickness: 1,
                                  height: 1,
                                  color: _C.border,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 22),

                          // ── Google ───────────────────────────────────────
                          Opacity(
                            opacity: _isLoading ? .5 : 1,
                            child: IgnorePointer(
                              ignoring: _isLoading,
                              child: GoogleAuthButton(
                                label: 'Continue with Google',
                                onPressed: () async =>
                                await _handleGoogleLogin(),
                              ),
                            ),
                          ),

                          // Pushes the sign-up prompt to the bottom on tall
                          // screens; scrolls normally when the keyboard is up.
                          const Spacer(),
                          const SizedBox(height: 24),

                          // ── Sign-up prompt ───────────────────────────────
                          Center(
                            child: TextButton(
                              onPressed: _isLoading
                                  ? null
                                  : () =>
                                  Navigator.pushNamed(context, '/signup'),
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                minimumSize: const Size(0, 44),
                                tapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text.rich(
                                TextSpan(
                                  text: "Don't have an account? ",
                                  style: TextStyle(
                                    color: _C.muted,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: 'Create account',
                                      style: TextStyle(
                                        color: _C.orange,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                                style: TextStyle(
                                  fontFamily: 'FiraSans',
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Error banner ─────────────────────────────────────────────────────────────
class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    final red = Colors.red.shade400;
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: red.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: red.withValues(alpha: 0.45)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline_rounded, color: red, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontFamily: 'FiraSans',
                  fontSize: 13.5,
                  height: 1.4,
                  color: _C.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Labelled text field ──────────────────────────────────────────────────────
class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.hint,
    required this.icon,
    required this.controller,
    this.focusNode,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.obscureText = false,
    this.enabled = true,
    this.suffix,
    this.validator,
    this.onChanged,
    this.onSubmitted,
  });

  final String label;
  final String hint;
  final IconData icon;
  final TextEditingController controller;
  final FocusNode? focusNode;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final bool obscureText;
  final bool enabled;
  final Widget? suffix;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  OutlineInputBorder _border(Color color, [double width = 1.5]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: color, width: width),
      );

  @override
  Widget build(BuildContext context) {
    final red = Colors.red.shade400;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'FiraSans',
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: _C.ink,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          focusNode: focusNode,
          enabled: enabled,
          obscureText: obscureText,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          autofillHints: autofillHints,
          onChanged: onChanged,
          onFieldSubmitted: onSubmitted,
          validator: validator,
          cursorColor: _C.orange,
          style: const TextStyle(
            fontFamily: 'FiraSans',
            fontSize: 16,
            color: _C.ink,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              fontFamily: 'FiraSans',
              fontSize: 15,
              color: _C.muted.withValues(alpha: 0.7),
            ),
            errorStyle: TextStyle(
              fontFamily: 'FiraSans',
              fontSize: 12.5,
              color: red,
            ),
            filled: true,
            fillColor: _C.pageBottom,
            prefixIcon: Icon(icon, color: _C.muted, size: 22),
            suffixIcon: suffix,
            contentPadding: const EdgeInsets.symmetric(
              vertical: 18,
              horizontal: 16,
            ),
            enabledBorder: _border(_C.border),
            disabledBorder: _border(_C.border),
            focusedBorder: _border(_C.orange, 2),
            errorBorder: _border(red),
            focusedErrorBorder: _border(red, 2),
          ),
        ),
      ],
    );
  }
}