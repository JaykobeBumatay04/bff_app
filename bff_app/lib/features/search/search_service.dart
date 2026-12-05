import '../../data/sample_data.dart';
import '../../data/sample_meals.dart';
import 'search_models.dart';

/// Data layer for Search, Category, Establishment Details, and Saved screens.
/// Currently reads from sample_meals.dart & sample_data.dart; swap with Supabase queries later.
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

  /// Finds an establishment by String ID (primary contract), or by Place/Meal.
  /// Returns `null` if no matching establishment exists (never defaults).
  EstablishmentDetail? resolveEstablishment(Object? arg) {
    if (arg is String) {
      final needle = arg.trim().toLowerCase();
      if (needle.isEmpty) return null;
      for (final e in sampleEstablishments) {
        if (e.id.toLowerCase() == needle) return e;
      }
      return null;
    }

    if (arg is EstablishmentDetail) return arg;

    if (arg is Place) {
      final nameNeedle = arg.name.trim().toLowerCase();
      for (final e in sampleEstablishments) {
        if (e.name.toLowerCase() == nameNeedle) return e;
      }
      return null;
    }

    if (arg is Meal) {
      for (final e in sampleEstablishments) {
        if (e.id == arg.placeId) return e;
      }
      return null;
    }

    return null;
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