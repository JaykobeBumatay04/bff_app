// Data classes for Search, Results, Establishment Details, and Saved items.

class Meal {
  const Meal({
    required this.id,
    required this.placeId,
    required this.placeName,
    required this.placeType,
    required this.name,
    required this.category,
    required this.price,
    required this.distanceMeters,
    required this.distanceLabel,
    this.rating,
    this.imageUrl,
  });

  final String id;
  final String placeId;
  final String placeName;
  final String placeType;
  final String name;
  final String category;
  final double price;
  final int distanceMeters;
  final String distanceLabel;
  final double? rating;
  final String? imageUrl;
}

class EstablishmentDetail {
  const EstablishmentDetail({
    required this.id,
    required this.name,
    required this.type,
    required this.address,
    required this.hours,
    required this.contact,
    required this.distanceMeters,
    required this.distanceLabel,
    required this.rating,
    required this.reviewCount,
    required this.priceRange,
    this.imageUrl,
    this.latitude,
    this.longitude,
  });

  final String id;
  final String name;
  final String type;
  final String address;
  final String hours;
  final String contact;
  final int distanceMeters;
  final String distanceLabel;
  final double? rating;
  final int reviewCount;
  final String priceRange;
  final String? imageUrl;
  final double? latitude;
  final double? longitude;
}

class SearchQuery {
  const SearchQuery({
    this.craving = '',
    this.budget,
  });

  final String craving;
  final double? budget;
}

class SearchFilters {
  const SearchFilters({
    this.categories = const {},
    this.establishmentTypes = const {},
    this.minPrice = 0,
    this.maxPrice,
  });

  final Set<String> categories;
  final Set<String> establishmentTypes;
  final double minPrice;
  final double? maxPrice;

  bool get hasActiveFilters =>
      categories.isNotEmpty ||
      establishmentTypes.isNotEmpty ||
      minPrice > 0 ||
      maxPrice != null;

  SearchFilters copyWith({
    Set<String>? categories,
    Set<String>? establishmentTypes,
    double? minPrice,
    double? maxPrice,
    bool clearMaxPrice = false,
  }) {
    return SearchFilters(
      categories: categories ?? this.categories,
      establishmentTypes: establishmentTypes ?? this.establishmentTypes,
      minPrice: minPrice ?? this.minPrice,
      maxPrice: clearMaxPrice ? null : (maxPrice ?? this.maxPrice),
    );
  }

  static const empty = SearchFilters();
}