import '../../data/sample_data.dart';
import '../../data/sample_meals.dart';
import 'search_models.dart';

/// Data layer for Search, Category, Establishment Details, and Saved screens.
/// Currently reads from sample_data.dart; swap with Supabase queries later.
class SearchService {
  SearchService._();

  static final SearchService instance = SearchService._();

  List<Meal> getAllMeals() => sampleMeals;

  List<EstablishmentDetail> getAllEstablishments() => sampleEstablishments;

  List<String> getCategories() => sampleCategories;

  List<String> getEstablishmentTypes() => sampleEstablishmentTypes;

  /// Returns all meals belonging to a specific establishment.
  List<Meal> getMenuForPlace(String placeId) {
    return sampleMeals.where((m) => m.placeId == placeId).toList();
  }

  /// Finds an establishment by id or name. Falls back to the first sample
  /// establishment if nothing matches (useful when opening a route directly).
  EstablishmentDetail resolveEstablishment(Object? arg) {
    if (arg is EstablishmentDetail) return arg;

    if (arg is Place) {
      return sampleEstablishments.firstWhere(
        (e) => e.name.toLowerCase() == arg.name.toLowerCase(),
        orElse: () => EstablishmentDetail(
          id: 'est_${arg.name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_')}',
          name: arg.name,
          type: arg.type,
          address: 'Sampaloc, Manila',
          hours: '7:00 AM – 9:00 PM',
          contact: 'Not listed',
          distanceMeters: 500,
          distanceLabel: arg.distance,
          rating: arg.rating,
          reviewCount: 0,
          priceRange: arg.priceRange,
          imageUrl: arg.imageUrl,
        ),
      );
    }

    if (arg is Meal) {
      return sampleEstablishments.firstWhere(
        (e) => e.id == arg.placeId || e.name.toLowerCase() == arg.placeName.toLowerCase(),
        orElse: () => sampleEstablishments.first,
      );
    }

    if (arg is String && arg.trim().isNotEmpty) {
      final needle = arg.trim().toLowerCase();
      return sampleEstablishments.firstWhere(
        (e) => e.id.toLowerCase() == needle || e.name.toLowerCase() == needle,
        orElse: () => sampleEstablishments.first,
      );
    }

    return sampleEstablishments.first;
  }

  /// Highest meal price in the catalog, used as the default slider ceiling
  /// when the user didn't enter a budget.
  double getMaxCatalogPrice() {
    if (sampleMeals.isEmpty) return 200;
    return sampleMeals
        .map((m) => m.price)
        .reduce((a, b) => a > b ? a : b);
  }
}