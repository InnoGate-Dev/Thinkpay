import 'package:flutter/material.dart';
import 'package:DayOne/core/constant/app_colors.dart';
import 'package:DayOne/core/storage/token_storage.dart';

class ForgotPassword extends StatefulWidget {
  const ForgotPassword({super.key});

  @override
  State<ForgotPassword> createState() => _ForgotPasswordState();
}

class _ForgotPasswordState extends State<ForgotPassword> {
  final _emailController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _submitted = false;
  late final Future<bool> _hasAuthToken;

  @override
  void initState() {
    super.initState();
    _hasAuthToken = TokenStorage().getToken().then(
      (token) => token?.trim().isNotEmpty == true,
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _handleSubmit() {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitted = true);
  }

  @override
  Widget build(BuildContext context) {
    final tc = ThemeColors.of(context);

    return Scaffold(
      backgroundColor: tc.background,
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: tc.text100, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        backgroundColor: tc.background,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [tc.cardGradientStart, tc.background],
            stops: const [0, .62],
          ),
        ),
        child: SafeArea(
        child: FutureBuilder<bool>(
          future: _hasAuthToken,
          builder: (context, snapshot) {
            final hasAuthToken = snapshot.data ?? false;
            return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.gutter, AppSpacing.md, AppSpacing.gutter, AppSpacing.gutter),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: AppSpacing.sm),
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: tc.accentDim,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.lock_reset_rounded, color: tc.accent, size: 27),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  _submitted ? 'Check your inbox' : 'Forgot password?',
                  style: AppTypography.headlineLg.copyWith(
                    color: tc.text100,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _submitted
                      ? 'We sent a password reset link to ${_emailController.text.trim()}. Check your inbox to continue.'
                      : "Enter the email address linked to your account and we'll send you a reset link.",
                  style: AppTypography.bodyMd.copyWith(color: tc.text70),
                ),
                const SizedBox(height: AppSpacing.lg),
                if (!_submitted) ...[
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _handleSubmit(),
                    autofillHints: const [AutofillHints.email],
                    style: AppTypography.bodyMd.copyWith(color: tc.text100),
                    decoration: InputDecoration(
                      labelText: 'Email address',
                      labelStyle: AppTypography.bodySm.copyWith(color: tc.text70),
                      prefixIcon: Icon(Icons.email_outlined, color: tc.text70, size: 22),
                      filled: true,
                      fillColor: tc.surface,
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        borderSide: BorderSide(color: tc.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        borderSide: BorderSide(color: tc.accent, width: 2),
                      ),
                      errorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        borderSide: BorderSide(color: tc.red),
                      ),
                      focusedErrorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        borderSide: BorderSide(color: tc.red, width: 2),
                      ),
                      contentPadding: const EdgeInsets.symmetric(vertical: AppSpacing.md, horizontal: AppSpacing.md),
                    ),
                    validator: (value) {
                      final email = value?.trim() ?? '';
                      if (email.isEmpty) return 'Please enter your email';
                      if (!RegExp(r'^[\w.\-+]+@[\w\-]+(\.[\w\-]+)+$').hasMatch(email)) {
                        return 'Enter a valid email address';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _handleSubmit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: tc.accent,
                        foregroundColor: tc.onAccent,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.full)),
                      ),
                      child: Text(
                        'Send reset link',
                        style: AppTypography.bodyMd.copyWith(fontWeight: FontWeight.w700, color: tc.onAccent),
                      ),
                    ),
                  ),
                ] else ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: tc.intelligenceAccentDim,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      border: Border.all(color: tc.intelligenceAccent.withValues(alpha: 0.35)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.check_circle_outline_rounded, color: tc.intelligenceAccent),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'If an account exists for this email, you’ll receive a reset link shortly.',
                            style: AppTypography.bodySm.copyWith(color: tc.text100),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                if (!hasAuthToken) ...[
                  Row(
                    children: [
                      Expanded(child: Divider(color: tc.border)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text('or', style: AppTypography.bodySm.copyWith(color: tc.text70)),
                      ),
                      Expanded(child: Divider(color: tc.border)),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pushNamed(context, '/login'),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: tc.border),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.full)),
                        foregroundColor: tc.text100,
                      ),
                      child: Text(
                        'Back to sign in',
                        style: AppTypography.bodyMd.copyWith(fontWeight: FontWeight.w600, color: tc.text100),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
              ],
            ),
            ));
          },
        ),
      ),
      ),
    );
  }
}
