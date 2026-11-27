/// Who is signed in and what they can do.
enum UserRole { user, admin }

class AuthUser {
  const AuthUser({required this.email, required this.role, this.name = ''});

  final String email;
  final UserRole role;
  final String name;
}

typedef _Account = ({String name, String password, UserRole role});

/// TEMPORARY demo auth. Swap the bodies of [signIn] / [register] / [signOut]
/// for Supabase later; screens only depend on this class's API.
///
/// Accounts live in memory, so registered accounts are lost on restart.
class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  final Map<String, _Account> _accounts = {
    'ana@ust.edu.ph': (name: 'Ana Santos', password: 'User1234', role: UserRole.user),
    'admin@bff.demo': (name: 'Admin', password: 'Admin1234', role: UserRole.admin),
  };

  AuthUser? _currentUser;
  AuthUser? get currentUser => _currentUser;

  static String _key(String email) => email.trim().toLowerCase();

  /// Returns the signed-in user, or null if the email/password is wrong.
  Future<AuthUser?> signIn(String email, String password) async {
    final key = _key(email);
    final account = _accounts[key];
    if (account == null || account.password != password) return null;
    return _currentUser = AuthUser(email: key, role: account.role, name: account.name);
  }

  /// Whether an account already uses this email (case-insensitive).
  Future<bool> isEmailRegistered(String email) async => _accounts.containsKey(_key(email));

  /// Creates a regular user account. Returns false if the email is taken.
  /// Does not sign the new user in.
  Future<bool> register({required String name, required String email, required String password}) async {
    final key = _key(email);
    if (_accounts.containsKey(key)) return false;
    _accounts[key] = (name: name.trim(), password: password, role: UserRole.user);
    return true;
  }

  Future<void> signOut() async {
    _currentUser = null;
  }
}
