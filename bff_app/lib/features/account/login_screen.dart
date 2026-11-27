import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/widgets.dart';
import 'auth_service.dart';

/// KB-01 Login, KB-02 Login error.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  /// Shown under the form when a field is empty (no red border).
  String? _formError;

  /// Shown on the password field (red border) for wrong credentials.
  String? _credentialsError;

  bool _loading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _clearErrors(String _) {
    if (_formError == null && _credentialsError == null) return;
    setState(() {
      _formError = null;
      _credentialsError = null;
    });
  }

  Future<void> _logIn() async {
    if (_loading) return;
    FocusScope.of(context).unfocus();

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      setState(() {
        _formError = 'Please fill in all fields';
        _credentialsError = null;
      });
      return;
    }

    setState(() {
      _loading = true;
      _formError = null;
      _credentialsError = null;
    });

    final user = await AuthService.instance.signIn(email, password);
    if (!mounted) return;

    if (user == null) {
      setState(() {
        _loading = false;
        _credentialsError = 'Wrong email or password';
      });
      return;
    }

    final route = user.role == UserRole.admin ? Routes.adminDashboard : Routes.home;
    Navigator.pushNamedAndRemoveUntil(context, route, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.xxl + AppSpacing.xl,
              AppSpacing.xl,
              AppSpacing.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: BffLogo(size: 88)),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'BFF',
                  textAlign: TextAlign.center,
                  style: AppText.h1.copyWith(fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.primary),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Eat Big, Spend Small',
                  textAlign: TextAlign.center,
                  style: AppText.body.copyWith(color: AppColors.textMuted),
                ),
                const SizedBox(height: AppSpacing.xxl + AppSpacing.lg),
                BffInput(
                  label: 'Email',
                  hint: 'you@email.com',
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  onChanged: _clearErrors,
                ),
                const SizedBox(height: AppSpacing.lg),
                BffInput(
                  label: 'Password',
                  hint: 'Enter your password',
                  controller: _passwordController,
                  obscureText: true,
                  errorText: _credentialsError,
                  textInputAction: TextInputAction.done,
                  onChanged: _clearErrors,
                  onSubmitted: (_) => _logIn(),
                ),
                if (_formError != null) ...[
                  const SizedBox(height: 6),
                  BffErrorText(_formError!),
                ],
                const SizedBox(height: AppSpacing.xxl + AppSpacing.sm),
                BffButton(label: 'Log in', onPressed: _loading ? null : _logIn),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text("Don't have an account? ", style: AppText.body.copyWith(color: AppColors.textMuted)),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => Navigator.pushNamed(context, Routes.register),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                        child: Text(
                          'Register',
                          style: AppText.body.copyWith(fontWeight: FontWeight.w700, color: AppColors.primary),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
