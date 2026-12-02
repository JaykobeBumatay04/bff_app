import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/supabase_client.dart';

/// Who is signed in and what they can do.
enum UserRole { user, admin }

class AuthUser {
  const AuthUser({
    required this.email,
    required this.role,
    this.id,
    this.name = '',
  });

  final String? id;
  final String email;
  final UserRole role;
  final String name;
}

/// Auth service backed by Supabase Auth and `public.profiles`.
class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  AuthUser? _currentUser;
  AuthUser? get currentUser => _currentUser;

  String? _lastError;
  String? get lastError => _lastError;

  static String _key(String email) => email.trim().toLowerCase();

  /// Restores the signed-in user from an existing Supabase session on startup.
  Future<void> restoreSession() async {
    if (!isSupabaseInitialized) return;
    final user = supabase.auth.currentUser;
    if (user == null) {
      _currentUser = null;
      return;
    }
    try {
      _currentUser = await _loadProfile(user);
    } catch (_) {
      _currentUser = null;
    }
  }

  /// Returns the signed-in user, or null if sign-in fails (check [lastError]).
  Future<AuthUser?> signIn(String email, String password) async {
    _lastError = null;
    if (!isSupabaseInitialized) {
      _lastError =
          'Supabase is not configured. Run with SUPABASE_URL and SUPABASE_ANON_KEY.';
      return null;
    }

    final key = _key(email);
    try {
      final response = await supabase.auth.signInWithPassword(
        email: key,
        password: password,
      );
      final user = response.user;
      if (user == null) {
        _lastError = 'Wrong email or password';
        return null;
      }
      return _currentUser = await _loadProfile(user);
    } on AuthException catch (e) {
      final msg = e.message.toLowerCase();
      if (msg.contains('invalid login credentials')) {
        _lastError = 'Wrong email or password';
      } else if (msg.contains('email not confirmed')) {
        _lastError = 'Email not confirmed. Confirm this user in Supabase Auth.';
      } else {
        _lastError = e.message;
      }
      return null;
    } catch (e) {
      _lastError = 'Login failed: $e';
      return null;
    }
  }

  /// Public clients cannot enumerate auth emails; signUp validates uniqueness.
  Future<bool> isEmailRegistered(String email) async => false;

  /// Creates a regular user account. Returns false if the email is taken.
  /// Does not sign the new user in.
  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    _lastError = null;
    if (!isSupabaseInitialized) {
      _lastError =
          'Supabase is not configured. Run with SUPABASE_URL and SUPABASE_ANON_KEY.';
      return false;
    }

    final key = _key(email);
    try {
      final response = await supabase.auth.signUp(
        email: key,
        password: password,
        data: {'name': name.trim()},
      );
      final identities = response.user?.identities;
      if (identities != null && identities.isEmpty) {
        _lastError = 'This email is already registered';
        return false;
      }
      if (response.session != null) {
        await supabase.auth.signOut();
      }
      return true;
    } on AuthException catch (e) {
      if (e.message.toLowerCase().contains('already registered')) {
        _lastError = 'This email is already registered';
        return false;
      }
      _lastError = e.message;
      return false;
    }
  }

  Future<void> signOut() async {
    if (isSupabaseInitialized) {
      await supabase.auth.signOut();
    }
    _currentUser = null;
  }

  Future<AuthUser> _loadProfile(User user) async {
    final profile = await supabase
        .from('profiles')
        .select('name, role')
        .eq('id', user.id)
        .maybeSingle();

    final roleStr = profile?['role'] as String?;
    final role = roleStr == 'admin' ? UserRole.admin : UserRole.user;
    final name = (profile?['name'] as String?) ??
        (user.userMetadata?['name'] as String?) ??
        '';

    return AuthUser(
      id: user.id,
      email: user.email ?? '',
      role: role,
      name: name,
    );
  }
}
