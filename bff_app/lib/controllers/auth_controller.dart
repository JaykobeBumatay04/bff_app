import 'package:flutter/foundation.dart';

import 'package:bff_app/models/auth_user.dart';
import 'package:bff_app/services/auth_service.dart';

/// Login and register form state and validation (KB-01–KB-04), plus the
/// signed-in session.
///
/// Each auth screen creates its own instance and disposes it, so form errors
/// start fresh every time a screen opens. The session getters read
/// [AuthService], so they agree across instances.
class AuthController extends ChangeNotifier {
  AuthController({AuthService? service}) : _service = service ?? AuthService.instance;

  final AuthService _service;
  bool _disposed = false;

  /// Key used when nobody is signed in (e.g. opening a route directly
  /// during development).
  static const String guestKey = '_guest';

  static const String _fillAll = 'Please fill in all fields';
  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  // ---- Session ----

  AuthUser? get currentUser => _service.currentUser;

  /// Key for per-user state in the other controllers.
  String get userKey => currentUser?.email ?? guestKey;

  /// Clears the signed-in user.
  Future<void> signOut() async {
    await _service.signOut();
    _notify();
  }

  // ---- Login (KB-01, KB-02) ----

  bool _loginLoading = false;
  bool get loginLoading => _loginLoading;

  /// Shown under the form when a field is empty (no red border).
  String? _loginFormError;
  String? get loginFormError => _loginFormError;

  /// Shown on the password field (red border) for wrong credentials.
  String? _loginCredentialsError;
  String? get loginCredentialsError => _loginCredentialsError;

  void clearLoginErrors() {
    if (_loginFormError == null && _loginCredentialsError == null) return;
    _loginFormError = null;
    _loginCredentialsError = null;
    _notify();
  }

  /// Validates and signs in. Returns the user on success; on failure returns
  /// null and sets [loginFormError] or [loginCredentialsError].
  ///
  /// Stays loading after success, so the button remains disabled while the
  /// screen navigates away.
  Future<AuthUser?> logIn(String email, String password) async {
    if (_loginLoading) return null;
    final trimmedEmail = email.trim();

    if (trimmedEmail.isEmpty || password.isEmpty) {
      _loginFormError = _fillAll;
      _loginCredentialsError = null;
      _notify();
      return null;
    }

    _loginLoading = true;
    _loginFormError = null;
    _loginCredentialsError = null;
    _notify();

    final user = await _service.signIn(trimmedEmail, password);
    if (_disposed) return user;

    if (user == null) {
      _loginLoading = false;
      _loginCredentialsError = _service.lastError ?? 'Wrong email or password';
      _notify();
    }
    return user;
  }

  // ---- Register (KB-03, KB-04) ----

  bool _registerLoading = false;
  bool get registerLoading => _registerLoading;

  String? _nameError;
  String? get nameError => _nameError;

  String? _emailError;
  String? get emailError => _emailError;

  String? _passwordError;
  String? get passwordError => _passwordError;

  String? _confirmError;
  String? get confirmError => _confirmError;

  void clearNameError() {
    if (_nameError == null) return;
    _nameError = null;
    _notify();
  }

  void clearEmailError() {
    if (_emailError == null) return;
    _emailError = null;
    _notify();
  }

  void clearPasswordError() {
    if (_passwordError == null) return;
    _passwordError = null;
    _notify();
  }

  void clearConfirmError() {
    if (_confirmError == null) return;
    _confirmError = null;
    _notify();
  }

  /// Validates and creates the account. Returns the new email (lowercased)
  /// on success; on failure returns null and sets the field errors.
  ///
  /// Stays loading after success, so the button remains disabled while the
  /// screen navigates away.
  Future<String?> register({
    required String name,
    required String email,
    required String password,
    required String confirm,
  }) async {
    if (_registerLoading) return null;

    final trimmedName = name.trim();
    final trimmedEmail = email.trim();

    String? nameError;
    String? emailError;
    String? passwordError;
    String? confirmError;

    if (trimmedName.isEmpty) nameError = _fillAll;

    if (trimmedEmail.isEmpty) {
      emailError = _fillAll;
    } else if (!_emailPattern.hasMatch(trimmedEmail)) {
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

    _registerLoading = true;
    _notify();

    // Only ask the service once the email itself is well-formed.
    if (emailError == null && await _service.isEmailRegistered(trimmedEmail)) {
      emailError = 'This email is already registered';
    }
    if (_disposed) return null;

    final hasErrors = nameError != null || emailError != null || passwordError != null || confirmError != null;
    if (hasErrors) {
      _registerLoading = false;
      _nameError = nameError;
      _emailError = emailError;
      _passwordError = passwordError;
      _confirmError = confirmError;
      _notify();
      return null;
    }

    final created = await _service.register(name: trimmedName, email: trimmedEmail, password: password);
    if (_disposed) return null;

    if (!created) {
      _registerLoading = false;
      _emailError = _service.lastError ?? 'This email is already registered';
      _notify();
      return null;
    }

    return trimmedEmail.toLowerCase();
  }

  // ---- Lifecycle ----

  /// Screens may be gone by the time a sign-in or register call returns.
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
