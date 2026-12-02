import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/widgets.dart';
import 'auth_service.dart';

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
  static const _fillAll = 'Please fill in all fields';
  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  String? _nameError;
  String? _emailError;
  String? _passwordError;
  String? _confirmError;

  bool _loading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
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
    if (_loading) return;
    FocusScope.of(context).unfocus();

    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final confirm = _confirmController.text;

    String? nameError;
    String? emailError;
    String? passwordError;
    String? confirmError;

    if (name.isEmpty) nameError = _fillAll;

    if (email.isEmpty) {
      emailError = _fillAll;
    } else if (!_emailPattern.hasMatch(email)) {
      emailError = 'Enter a valid email address';
    }

    if (password.isEmpty) {
      passwordError = _fillAll;
    } else if (password.length < 8) {
      passwordError = 'Use at least 8 characters';
    }

    if (confirm.isEmpty) {
      confirmError = _fillAll;
    } else if (confirm != password) {
      confirmError = "Passwords don't match";
    }

    setState(() => _loading = true);

    // Only ask the service once the email itself is well-formed.
    if (emailError == null && await AuthService.instance.isEmailRegistered(email)) {
      emailError = 'This email is already registered';
    }
    if (!mounted) return;

    final hasErrors = nameError != null || emailError != null || passwordError != null || confirmError != null;
    if (hasErrors) {
      setState(() {
        _loading = false;
        _nameError = nameError;
        _emailError = emailError;
        _passwordError = passwordError;
        _confirmError = confirmError;
      });
      return;
    }

    final created = await AuthService.instance.register(name: name, email: email, password: password);
    if (!mounted) return;

    if (!created) {
      setState(() {
        _loading = false;
        _emailError = AuthService.instance.lastError ?? 'This email is already registered';
      });
      return;
    }

    showBffToast(context, 'Account created. Please log in.');
    _backToLogin(email.toLowerCase());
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Join BFF', style: AppText.h1),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Find meals that fit your budget near campus.',
                  style: AppText.body.copyWith(color: AppColors.textMuted),
                ),
                const SizedBox(height: AppSpacing.xl),
                BffInput(
                  label: 'Full name',
                  hint: 'Juan Dela Cruz',
                  controller: _nameController,
                  keyboardType: TextInputType.name,
                  textInputAction: TextInputAction.next,
                  errorText: _nameError,
                  onChanged: (_) {
                    if (_nameError != null) setState(() => _nameError = null);
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                BffInput(
                  label: 'Email',
                  hint: 'you@email.com',
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  errorText: _emailError,
                  onChanged: (_) {
                    if (_emailError != null) setState(() => _emailError = null);
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                BffInput(
                  label: 'Password',
                  hint: 'At least 8 characters',
                  controller: _passwordController,
                  obscureText: true,
                  textInputAction: TextInputAction.next,
                  errorText: _passwordError,
                  onChanged: (_) {
                    if (_passwordError != null) setState(() => _passwordError = null);
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                BffInput(
                  label: 'Confirm password',
                  hint: 'Re-enter password',
                  controller: _confirmController,
                  obscureText: true,
                  textInputAction: TextInputAction.done,
                  errorText: _confirmError,
                  onChanged: (_) {
                    if (_confirmError != null) setState(() => _confirmError = null);
                  },
                  onSubmitted: (_) => _register(),
                ),
                const SizedBox(height: AppSpacing.xxl + AppSpacing.sm),
                BffButton(label: 'Register', onPressed: _loading ? null : _register),
                const SizedBox(height: AppSpacing.lg),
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
    );
  }
}
