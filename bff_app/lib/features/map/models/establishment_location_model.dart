/// Lightweight location model for establishments plotted on the map.
class EstablishmentLocationModel {
  const EstablishmentLocationModel({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    this.address = '',
    this.imageUrl,
  });

  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final String address;
  final String? imageUrl;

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
      address: json['address']?.toString().trim() ?? '',
      imageUrl: imageUrl,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'lat': latitude,
        'lng': longitude,
        'address': address,
        'image_url': imageUrl,
      };

  EstablishmentLocationModel copyWith({
    String? id,
    String? name,
    double? latitude,
    double? longitude,
    String? address,
    String? imageUrl,
    bool clearImageUrl = false,
  }) {
    return EstablishmentLocationModel(
      id: id ?? this.id,
      name: name ?? this.name,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      address: address ?? this.address,
      imageUrl: clearImageUrl ? null : (imageUrl ?? this.imageUrl),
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
        other.address == address &&
        other.imageUrl == imageUrl;
  }

  @override
  int get hashCode => Object.hash(id, name, latitude, longitude, address, imageUrl);

  @override
  String toString() {
    return 'EstablishmentLocationModel('
        'id: $id, '
        'name: $name, '
        'latitude: $latitude, '
        'longitude: $longitude, '
        'address: $address, '
        'imageUrl: $imageUrl'
        ')';
  }

  static double? _toDouble(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim());
    return null;
  }
}

