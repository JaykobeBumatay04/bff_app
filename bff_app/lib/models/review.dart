import '../utils/json_utils.dart';

class Review {
  final String id;
  final String placeId;
  final String userId;
  final int rating;
  final String comment;
  final String? photoPath;
  final DateTime createdAt;

  const Review({
    required this.id,
    required this.placeId,
    required this.userId,
    required this.rating,
    this.comment = '',
    this.photoPath,
    required this.createdAt,
  });

  factory Review.fromJson(Map<String, dynamic> json) => Review(
        id: json['id'] as String,
        placeId: json['establishment_id'] as String,
        userId: json['user_id'] as String,
        rating: (json['rating'] as num).toInt(),
        comment: (json['comment'] as String?) ?? '',
        photoPath: json['photo_path'] as String?,
        createdAt: parseDate(json['created_at']),
      );

  Review copyWith({int? rating, String? comment, String? photoPath}) => Review(
        id: id,
        placeId: placeId,
        userId: userId,
        rating: rating ?? this.rating,
        comment: comment ?? this.comment,
        photoPath: photoPath ?? this.photoPath,
        createdAt: createdAt,
      );
}
