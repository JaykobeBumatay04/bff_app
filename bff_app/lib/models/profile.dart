import '../utils/enums.dart';
import '../utils/json_utils.dart';

class Profile {
  final String id;
  final String email;
  final String name;
  final UserRole role;
  final DateTime createdAt;

  const Profile({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    required this.createdAt,
  });

  bool get isAdmin => role == UserRole.admin;

  factory Profile.fromJson(Map<String, dynamic> json) => Profile(
        id: json['id'] as String,
        email: json['email'] as String,
        name: (json['name'] as String?) ?? '',
        role: UserRole.fromDb((json['role'] as String?) ?? 'user'),
        createdAt: parseDate(json['created_at']),
      );

  /// Users may only update their own name (RLS blocks role changes).
  Map<String, dynamic> toUpdateJson() => {'name': name};

  Profile copyWith({String? name}) => Profile(
        id: id,
        email: email,
        name: name ?? this.name,
        role: role,
        createdAt: createdAt,
      );
}
