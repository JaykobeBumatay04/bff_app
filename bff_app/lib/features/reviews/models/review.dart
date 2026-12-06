import 'dart:typed_data';

/// A single rating and review for an establishment
class Review {
  const Review({
    required this.id,
    required this.establishmentId,
    required this.userId,
    required this.userName,
    required this.rating,
    required this.comment,
    required this.createdAt,
    this.photoUrl,
    this.photoBytes,
  });

  final String id;
  final String establishmentId;
  final String userId;
  final String userName;
  final int rating;
  final String comment;
  final DateTime createdAt;
  final String? photoUrl;
  final Uint8List? photoBytes;

  bool get hasNetworkPhoto => photoUrl != null && photoUrl!.trim().isNotEmpty;
  bool get hasLocalPhoto => photoBytes != null && photoBytes!.isNotEmpty;

  static Review? tryFromJson(
    Map<String, dynamic> json, {
    String? resolvedPhotoUrl,
  }) {
    final id = json['id']?.toString().trim();
    final establishmentId = json['establishment_id']?.toString().trim();
    final rawRating = json['rating'];
    final rating = rawRating is num ? rawRating.toInt() : int.tryParse('$rawRating');

    if (id == null || id.isEmpty || establishmentId == null || establishmentId.isEmpty || rating == null) {
      return null;
    }

    String profileName = '';
    final profile = json['profiles'];
    if (profile is Map) {
      profileName = profile['name']?.toString().trim() ?? '';
    }

    return Review(
      id: id,
      establishmentId: establishmentId,
      userId: json['user_id']?.toString().trim() ?? '',
      userName: profileName.isNotEmpty ? profileName : 'Thomasian',
      rating: rating.clamp(1, 5),
      comment: json['comment']?.toString() ?? '',
      photoUrl: resolvedPhotoUrl ?? json['photo_url']?.toString().trim(),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}