import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:bff_app/core/routes.dart';
import 'package:bff_app/core/theme/app_colors.dart';
import 'package:bff_app/core/theme/app_spacing.dart';
import 'package:bff_app/core/theme/app_text.dart';
import 'package:bff_app/views/widgets/widgets.dart';
import 'package:bff_app/controllers/auth_controller.dart';
import 'package:bff_app/models/auth_user.dart';

/// KB-01 Login, KB-02 Login error.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _auth = AuthController();

  bool _readRouteArgs = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Register passes the new email as an argument when Login wasn't under it.
    if (_readRouteArgs) return;
    _readRouteArgs = true;
    final email = ModalRoute.of(context)?.settings.arguments;
    if (email is String) _emailController.text = email;
  }

  Future<void> _openRegister() async {
    // Untyped on purpose: routes from MaterialApp.routes are
    // MaterialPageRoute<dynamic>, so pushNamed<String> throws a cast error.
    final email = await Navigator.pushNamed(context, Routes.register);
    if (!mounted || email is! String) return;
    _emailController.text = email;
    _passwordController.clear();
    _auth.clearLoginErrors();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _auth.dispose();
    super.dispose();
  }

  void _clearErrors(String _) => _auth.clearLoginErrors();

  Future<void> _logIn() async {
    if (_auth.loginLoading) return;
    FocusScope.of(context).unfocus();

    final user = await _auth.logIn(_emailController.text, _passwordController.text);
    if (!mounted || user == null) return;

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
            child: ListenableBuilder(
              listenable: _auth,
              builder: (context, _) {
                final formError = _auth.loginFormError;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: BffLogo(size: 88)),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'BFF',
                      textAlign: TextAlign.center,
                      style: AppText.h1.copyWith(fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.primary),
                    ),
                    const SizedBox(height: AppSpacing.xs),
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
                      errorText: _auth.loginCredentialsError,
                      textInputAction: TextInputAction.done,
                      onChanged: _clearErrors,
                      onSubmitted: (_) => _logIn(),
                    ),
                    if (formError != null) ...[
                      const SizedBox(height: 6),
                      BffErrorText(formError),
                    ],
                    const SizedBox(height: AppSpacing.xxl + AppSpacing.sm),
                    BffButton(label: 'Log in', onPressed: _auth.loginLoading ? null : _logIn),
                    // The link's own 8px tap padding makes up the rest of the 16 gap.
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text("Don't have an account? ", style: AppText.body.copyWith(color: AppColors.textMuted)),
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: _openRegister,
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
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
