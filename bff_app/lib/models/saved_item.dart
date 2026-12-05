import '../utils/json_utils.dart';

class SavedItem {
  final String id;
  final String userId;
  final String? placeId;
  final String? mealId;
  final DateTime createdAt;

  const SavedItem({
    required this.id,
    required this.userId,
    this.placeId,
    this.mealId,
    required this.createdAt,
  });

  bool get isPlace => placeId != null;
  bool get isMeal => mealId != null;

  factory SavedItem.fromJson(Map<String, dynamic> json) => SavedItem(
        id: json['id'] as String,
        userId: json['user_id'] as String,
        placeId: json['establishment_id'] as String?,
        mealId: json['meal_id'] as String?,
        createdAt: parseDate(json['created_at']),
      );
}
