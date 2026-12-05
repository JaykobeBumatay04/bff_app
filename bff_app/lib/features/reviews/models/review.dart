/// A single rating and review for an establishment.
class Review {
  const Review({
    required this.id,
    required this.establishmentId,
    required this.userId,
    required this.authorName,
    required this.rating,
    required this.comment,
    required this.createdAt,
    this.photoUrl,
  });

  final String id;
  final String establishmentId;
  final String userId;
  final String authorName;
  final int rating;
  final String comment;
  final DateTime createdAt;
  final String? photoUrl;

  bool get hasPhoto => photoUrl != null && photoUrl!.trim().isNotEmpty;

  static Review? tryFromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString().trim();
    final establishmentId = json['establishment_id']?.toString().trim();
    final rawRating = json['rating'];
    final rating = rawRating is num ? rawRating.toInt() : int.tryParse('$rawRating');

    if (id == null || id.isEmpty || establishmentId == null || establishmentId.isEmpty || rating == null) {
      return null;
    }

    final rawAuthor = json['author_name']?.toString().trim();
    return Review(
      id: id,
      establishmentId: establishmentId,
      userId: json['user_id']?.toString().trim() ?? '',
      authorName: (rawAuthor != null && rawAuthor.isNotEmpty) ? rawAuthor : 'Anonymous',
      rating: rating.clamp(1, 5),
      comment: json['comment']?.toString() ?? '',
      photoUrl: json['photo_url']?.toString(),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'establishment_id': establishmentId,
    'user_id': userId,
    'rating': rating,
    'comment': comment,
    if (photoUrl != null) 'photo_url': photoUrl,
    'created_at': createdAt.toIso8601String(),
  };
}