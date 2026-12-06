import '../utils/enums.dart';
import '../utils/json_utils.dart';

class Meal {
  final String id;
  final String placeId;
  final String name;
  final double price;
  final String category;
  final String? imageUrl;
  final bool isAvailable;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Meal({
    required this.id,
    required this.placeId,
    required this.name,
    required this.price,
    this.category = MealCategory.other,
    this.imageUrl,
    this.isAvailable = true,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Meal.fromJson(Map<String, dynamic> json) => Meal(
        id: json['id'] as String,
        placeId: json['establishment_id'] as String,
        name: json['name'] as String,
        price: parseDouble(json['price']),
        category: (json['category'] as String?) ?? MealCategory.other,
        imageUrl: json['image_url'] as String?,
        isAvailable: (json['is_available'] as bool?) ?? true,
        createdAt: parseDate(json['created_at']),
        updatedAt: parseDate(json['updated_at']),
      );

  Map<String, dynamic> toWriteJson() => {
        'establishment_id': placeId,
        'name': name,
        'price': price,
        'category': category,
        'image_url': imageUrl,
        'is_available': isAvailable,
      };

  Meal copyWith({
    String? name,
    double? price,
    String? category,
    String? imageUrl,
    bool? isAvailable,
  }) =>
      Meal(
        id: id,
        placeId: placeId,
        name: name ?? this.name,
        price: price ?? this.price,
        category: category ?? this.category,
        imageUrl: imageUrl ?? this.imageUrl,
        isAvailable: isAvailable ?? this.isAvailable,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );
}
