import 'dart:typed_data';

/// A single rating and review for an establishment
class Review {
  const Review({
    required this.id,
    required this.establishmentId,
    required this.userId,
    required this.userName,
    required this.userEmail,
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
  final String userEmail;
  final int rating;
  final String comment;
  final DateTime createdAt;
  final String? photoUrl;
  final Uint8List? photoBytes;

  bool get hasNetworkPhoto => photoUrl != null && photoUrl!.trim().isNotEmpty;
  bool get hasLocalPhoto => photoBytes != null && photoBytes!.isNotEmpty;

  static Review? tryFromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString().trim();
    final establishmentId = json['establishment_id']?.toString().trim();
    final rawRating = json['rating'];
    final rating = rawRating is num ? rawRating.toInt() : int.tryParse('$rawRating');

    if (id == null || id.isEmpty || establishmentId == null || establishmentId.isEmpty || rating == null) {
      return null;
    }

    // Read joined profile info if returned by Supabase
    final profile = json['profiles'];
    String joinedName = '';
    String joinedEmail = '';
    if (profile is Map<String, dynamic>) {
      joinedName = profile['name']?.toString().trim() ?? '';
      joinedEmail = profile['email']?.toString().trim() ?? '';
    }

    final rawName = json['user_name']?.toString().trim() ?? joinedName;
    final rawEmail = json['user_email']?.toString().trim() ?? joinedEmail;

    return Review(
      id: id,
      establishmentId: establishmentId,
      userId: json['user_id']?.toString().trim() ?? '',
      userName: rawName.isNotEmpty ? rawName : 'Thomasian',
      userEmail: rawEmail,
      rating: rating.clamp(1, 5),
      comment: json['comment']?.toString() ?? '',
      photoUrl: json['photo_url']?.toString(),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toInsertJson() => {
    'establishment_id': establishmentId,
    'user_id': userId,
    'rating': rating,
    'comment': comment,
  };
}