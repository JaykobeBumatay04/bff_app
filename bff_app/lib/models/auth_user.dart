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
