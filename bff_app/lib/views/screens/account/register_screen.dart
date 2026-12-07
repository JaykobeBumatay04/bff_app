import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:bff_app/core/routes.dart';
import 'package:bff_app/core/theme/app_colors.dart';
import 'package:bff_app/core/theme/app_spacing.dart';
import 'package:bff_app/core/theme/app_text.dart';
import 'package:bff_app/views/widgets/widgets.dart';
import 'package:bff_app/controllers/auth_controller.dart';

/// KB-03 Register, KB-04 Register error.
///
/// On success it returns to Login with the new email. When opened from Login
/// it pops with the email as the route result; otherwise it replaces itself
/// with Login, passing the email as the route argument.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _auth = AuthController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _auth.dispose();
    super.dispose();
  }

  void _backToLogin([String? email]) {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop(email);
    } else {
      navigator.pushReplacementNamed(Routes.login, arguments: email);
    }
  }

  Future<void> _register() async {
    if (_auth.registerLoading) return;
    FocusScope.of(context).unfocus();

    final email = await _auth.register(
      name: _nameController.text,
      email: _emailController.text,
      password: _passwordController.text,
      confirm: _confirmController.text,
    );
    if (!mounted || email == null) return;

    showBffToast(context, 'Account created. Please log in.');
    _backToLogin(email);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.surface,
        // Always show the arrow: with nothing to pop, it opens Login instead.
        appBar: BffAppBar(title: 'Create account', showBack: true, onBack: _backToLogin),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.xl, AppSpacing.xl, AppSpacing.xl),
            child: ListenableBuilder(
              listenable: _auth,
              builder: (context, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Join BFF', style: AppText.h1),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Find meals that fit your budget near campus.',
                    style: AppText.body.copyWith(color: AppColors.textMuted),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  BffInput(
                    label: 'Full name',
                    hint: 'Juan Dela Cruz',
                    controller: _nameController,
                    keyboardType: TextInputType.name,
                    textInputAction: TextInputAction.next,
                    errorText: _auth.nameError,
                    onChanged: (_) => _auth.clearNameError(),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  BffInput(
                    label: 'Email',
                    hint: 'you@email.com',
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    errorText: _auth.emailError,
                    onChanged: (_) => _auth.clearEmailError(),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  BffInput(
                    label: 'Password',
                    hint: 'At least 8 characters',
                    controller: _passwordController,
                    obscureText: true,
                    textInputAction: TextInputAction.next,
                    errorText: _auth.passwordError,
                    onChanged: (_) => _auth.clearPasswordError(),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  BffInput(
                    label: 'Confirm password',
                    hint: 'Re-enter password',
                    controller: _confirmController,
                    obscureText: true,
                    textInputAction: TextInputAction.done,
                    errorText: _auth.confirmError,
                    onChanged: (_) => _auth.clearConfirmError(),
                    onSubmitted: (_) => _register(),
                  ),
                  const SizedBox(height: AppSpacing.xxl + AppSpacing.sm),
                  BffButton(label: 'Register', onPressed: _auth.registerLoading ? null : _register),
                  // The link's own 8px tap padding makes up the rest of the 16 gap.
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Already have an account? ', style: AppText.body.copyWith(color: AppColors.textMuted)),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _backToLogin,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                          child: Text(
                            'Log in',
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
      ),
    );
  }
}
