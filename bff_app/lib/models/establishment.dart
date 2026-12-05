import '../utils/json_utils.dart';

/// A food establishment shown in lists such as Home's "Nearby establishments"
/// as well as detailed views.
class Establishment {
  final String id;
  final String name;
  final String type;
  final String address;
  final String hours;
  final String contact;
  final String distance;
  final String? imageUrl;
  final double rating;
  final int reviewCount;
  final String priceRange;
  final double? lat;
  final double? lng;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  Establishment({
    this.id = '',
    required this.name,
    required this.type,
    this.address = '',
    this.hours = '',
    this.contact = '',
    this.distance = '',
    this.imageUrl,
    this.rating = 0.0,
    this.reviewCount = 0,
    this.priceRange = '',
    this.lat,
    this.lng,
    this.isActive = true,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.fromMillisecondsSinceEpoch(0),
        updatedAt = updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);

  factory Establishment.fromJson(Map<String, dynamic> json) => Establishment(
        id: (json['id'] as String?) ?? '',
        name: json['name'] as String,
        type: json['type'] as String,
        address: (json['address'] as String?) ?? '',
        hours: (json['hours'] as String?) ?? '',
        contact: (json['contact'] as String?) ?? '',
        distance: (json['distance'] as String?) ?? '',
        imageUrl: json['image_url'] as String?,
        rating: parseDouble(json['rating']),
        reviewCount: (json['review_count'] as num?)?.toInt() ?? 0,
        priceRange: (json['price_range'] as String?) ?? '',
        lat: parseDoubleOrNull(json['lat']),
        lng: parseDoubleOrNull(json['lng']),
        isActive: (json['is_active'] as bool?) ?? true,
        createdAt: json['created_at'] != null
            ? parseDate(json['created_at'])
            : DateTime.fromMillisecondsSinceEpoch(0),
        updatedAt: json['updated_at'] != null
            ? parseDate(json['updated_at'])
            : DateTime.fromMillisecondsSinceEpoch(0),
      );

  /// Writable columns only. rating/review_count are trigger-managed;
  /// distance is typically computed client-side or from a query.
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
    String? distance,
    String? imageUrl,
    double? rating,
    int? reviewCount,
    String? priceRange,
    double? lat,
    double? lng,
    bool? isActive,
    DateTime? updatedAt,
  }) =>
      Establishment(
        id: id,
        name: name ?? this.name,
        type: type ?? this.type,
        address: address ?? this.address,
        hours: hours ?? this.hours,
        contact: contact ?? this.contact,
        distance: distance ?? this.distance,
        imageUrl: imageUrl ?? this.imageUrl,
        rating: rating ?? this.rating,
        reviewCount: reviewCount ?? this.reviewCount,
        priceRange: priceRange ?? this.priceRange,
        lat: lat ?? this.lat,
        lng: lng ?? this.lng,
        isActive: isActive ?? this.isActive,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
}