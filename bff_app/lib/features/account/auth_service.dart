/// Who is signed in and what they can do.
enum UserRole { user, admin }

class AuthUser {
  const AuthUser({required this.email, required this.role});

  final String email;
  final UserRole role;
}

/// TEMPORARY demo auth. Swap the body of [signIn] / [signOut] for Supabase
/// later; screens only depend on this class's API.
class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  static const Map<String, ({String password, UserRole role})> _demoAccounts = {
    'ana@ust.edu.ph': (password: 'User1234', role: UserRole.user),
    'admin@bff.demo': (password: 'Admin1234', role: UserRole.admin),
  };

  AuthUser? _currentUser;
  AuthUser? get currentUser => _currentUser;

  /// Returns the signed-in user, or null if the email/password is wrong.
  Future<AuthUser?> signIn(String email, String password) async {
    final key = email.trim().toLowerCase();
    final account = _demoAccounts[key];
    if (account == null || account.password != password) return null;
    return _currentUser = AuthUser(email: key, role: account.role);
  }

  Future<void> signOut() async {
    _currentUser = null;
  }
}
