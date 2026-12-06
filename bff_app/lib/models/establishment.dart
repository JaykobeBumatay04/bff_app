import '../utils/json_utils.dart';

class Establishment {
  final String id;
  final String name;
  final String type;
  final String address;
  final String hours;
  final String contact;
  final String? imageUrl;
  final double rating;
  final int reviewCount;
  final String priceRange;
  final double? lat;
  final double? lng;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Establishment({
    required this.id,
    required this.name,
    required this.type,
    this.address = '',
    this.hours = '',
    this.contact = '',
    this.imageUrl,
    this.rating = 0.0,
    this.reviewCount = 0,
    this.priceRange = '',
    this.lat,
    this.lng,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Establishment.fromJson(Map<String, dynamic> json) => Establishment(
        id: json['id'] as String,
        name: json['name'] as String,
        type: json['type'] as String,
        address: (json['address'] as String?) ?? '',
        hours: (json['hours'] as String?) ?? '',
        contact: (json['contact'] as String?) ?? '',
        imageUrl: json['image_url'] as String?,
        rating: parseDouble(json['rating']),
        reviewCount: (json['review_count'] as num?)?.toInt() ?? 0,
        priceRange: (json['price_range'] as String?) ?? '',
        lat: parseDoubleOrNull(json['lat']),
        lng: parseDoubleOrNull(json['lng']),
        isActive: (json['is_active'] as bool?) ?? true,
        createdAt: parseDate(json['created_at']),
        updatedAt: parseDate(json['updated_at']),
      );

  /// Writable columns only. rating/review_count are trigger-managed.
  Map<String, dynamic> toWriteJson() => {
        'name': name,
        'type': type,
        'address': address,
        'hours': hours,
        'contact': contact,
        'image_url': imageUrl,
        'price_range': priceRange,
        'lat': lat,
        'lng': lng,
        'is_active': isActive,
      };

  Establishment copyWith({
    String? name,
    String? type,
    String? address,
    String? hours,
    String? contact,
    String? imageUrl,
    String? priceRange,
    double? lat,
    double? lng,
    bool? isActive,
  }) =>
      Establishment(
        id: id,
        name: name ?? this.name,
        type: type ?? this.type,
        address: address ?? this.address,
        hours: hours ?? this.hours,
        contact: contact ?? this.contact,
        imageUrl: imageUrl ?? this.imageUrl,
        rating: rating,
        reviewCount: reviewCount,
        priceRange: priceRange ?? this.priceRange,
        lat: lat ?? this.lat,
        lng: lng ?? this.lng,
        isActive: isActive ?? this.isActive,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );
}
