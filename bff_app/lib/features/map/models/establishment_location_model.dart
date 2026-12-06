/// Lightweight location model for establishments plotted on the map.
///
/// Mirrors the `public.establishments` schema (`id`, `name`, `type`, `address`,
/// `hours`, `contact`, `image_url`, `rating`, `review_count`, `price_range`,
/// `lat`, `lng`, `is_active`).
class EstablishmentLocationModel {
  const EstablishmentLocationModel({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    this.type = '',
    this.address = '',
    this.hours = '',
    this.contact = '',
    this.imageUrl,
    this.rating = 0.0,
    this.reviewCount = 0,
    this.priceRange = '',
    this.isActive = true,
  });

  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final String type;
  final String address;
  final String hours;
  final String contact;
  final String? imageUrl;
  final double rating;
  final int reviewCount;
  final String priceRange;
  final bool isActive;

  /// Parses an establishment row from Supabase or JSON.
  ///
  /// Throws a [FormatException] if `id`, `name`, or valid coordinates are missing.
  factory EstablishmentLocationModel.fromJson(Map<String, dynamic> json) {
    final parsed = tryFromJson(json);
    if (parsed == null) {
      throw const FormatException(
        'EstablishmentLocationModel requires non-empty id, name, latitude, and longitude.',
      );
    }
    return parsed;
  }

  /// Returns `null` when the row lacks usable map coordinates or identity fields.
  static EstablishmentLocationModel? tryFromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString().trim() ?? '';
    final name = json['name']?.toString().trim() ?? '';
    final latitude = _toDouble(json['lat'] ?? json['latitude']);
    final longitude = _toDouble(json['lng'] ?? json['longitude']);

    if (id.isEmpty || name.isEmpty || latitude == null || longitude == null) {
      return null;
    }
    if (!latitude.isFinite || !longitude.isFinite) {
      return null;
    }

    final rawImageUrl = (json['image_url'] ?? json['imageUrl'])?.toString().trim();
    final imageUrl = (rawImageUrl == null || rawImageUrl.isEmpty) ? null : rawImageUrl;

    return EstablishmentLocationModel(
      id: id,
      name: name,
      latitude: latitude,
      longitude: longitude,
      type: json['type']?.toString().trim() ?? '',
      address: json['address']?.toString().trim() ?? '',
      hours: json['hours']?.toString().trim() ?? '',
      contact: json['contact']?.toString().trim() ?? '',
      imageUrl: imageUrl,
      rating: _toDouble(json['rating']) ?? 0.0,
      reviewCount: _toInt(json['review_count'] ?? json['reviewCount']) ?? 0,
      priceRange: (json['price_range'] ?? json['priceRange'])?.toString().trim() ?? '',
      isActive: _toBool(json['is_active'] ?? json['isActive']) ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type,
        'address': address,
        'hours': hours,
        'contact': contact,
        'image_url': imageUrl,
        'rating': rating,
        'review_count': reviewCount,
        'price_range': priceRange,
        'lat': latitude,
        'lng': longitude,
        'is_active': isActive,
      };

  EstablishmentLocationModel copyWith({
    String? id,
    String? name,
    double? latitude,
    double? longitude,
    String? type,
    String? address,
    String? hours,
    String? contact,
    String? imageUrl,
    bool clearImageUrl = false,
    double? rating,
    int? reviewCount,
    String? priceRange,
    bool? isActive,
  }) {
    return EstablishmentLocationModel(
      id: id ?? this.id,
      name: name ?? this.name,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      type: type ?? this.type,
      address: address ?? this.address,
      hours: hours ?? this.hours,
      contact: contact ?? this.contact,
      imageUrl: clearImageUrl ? null : (imageUrl ?? this.imageUrl),
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      priceRange: priceRange ?? this.priceRange,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is EstablishmentLocationModel &&
        other.id == id &&
        other.name == name &&
        other.latitude == latitude &&
        other.longitude == longitude &&
        other.type == type &&
        other.address == address &&
        other.hours == hours &&
        other.contact == contact &&
        other.imageUrl == imageUrl &&
        other.rating == rating &&
        other.reviewCount == reviewCount &&
        other.priceRange == priceRange &&
        other.isActive == isActive;
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        latitude,
        longitude,
        type,
        address,
        hours,
        contact,
        imageUrl,
        rating,
        reviewCount,
        priceRange,
        isActive,
      );

  @override
  String toString() {
    return 'EstablishmentLocationModel('
        'id: $id, '
        'name: $name, '
        'type: $type, '
        'latitude: $latitude, '
        'longitude: $longitude, '
        'address: $address, '
        'imageUrl: $imageUrl, '
        'isActive: $isActive'
        ')';
  }

  static double? _toDouble(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim());
    return null;
  }

  static int? _toInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim());
    return null;
  }

  static bool? _toBool(Object? value) {
    if (value is bool) return value;
    if (value is String) {
      final normalized = value.trim().toLowerCase();
      if (normalized == 'true') return true;
      if (normalized == 'false') return false;
    }
    return null;
  }
}

