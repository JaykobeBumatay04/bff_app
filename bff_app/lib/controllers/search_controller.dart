import 'package:flutter/foundation.dart';

import 'package:bff_app/controllers/app_state.dart';
import 'package:bff_app/models/search_models.dart';
import 'package:bff_app/services/search_service.dart';

/// Exact validation copy from the hi-fi mockups and flowchart (RJ-03).
const String kBudgetValidationError = 'Please enter a valid budget greater than ₱0.';

/// Controller for RJ-01 to RJ-12 (Search, Results, Filters, Details, Saved).
class BffSearchController extends ChangeNotifier {
  BffSearchController({
    SearchService? service,
    AppState? appState,
  })  : _service = service ?? SearchService.instance,
        _appState = appState ?? AppState.instance;

  final SearchService _service;
  final AppState _appState;

  static final Map<String, Set<String>> _savedMealIdsByUser = {};
  static final Map<String, Set<String>> _savedPlaceIdsByUser = {};
  static final ValueNotifier<int> _savedVersion = ValueNotifier<int>(0);
  static String? _loadedUserId;
  static bool _isLoadingSaved = false;

  /// Listenable that notifies whenever saved meals or places change.
  static Listenable get savedListenable => _savedVersion;

  bool get isLoadingSaved => _isLoadingSaved;

  String get _savedUserKey => _service.currentUserId ?? _appState.userKey;

  // ---- Validation (RJ-01 to RJ-04) ----

  /// Validates the raw budget text.
  /// - Empty string is valid (optional budget).
  /// - Non-numeric or <= 0 returns [kBudgetValidationError].
  String? validateBudgetInput(String rawBudget) {
    final trimmed = rawBudget.trim();
    if (trimmed.isEmpty) return null;
    final parsed = double.tryParse(trimmed);
    if (parsed == null || parsed <= 0) {
      return kBudgetValidationError;
    }
    return null;
  }

  /// Parses a valid budget string into a positive double, or null if empty.
  double? parseBudget(String rawBudget) {
    final trimmed = rawBudget.trim();
    if (trimmed.isEmpty) return null;
    final parsed = double.tryParse(trimmed);
    if (parsed == null || parsed <= 0) return null;
    return parsed;
  }

  /// Returns true when both fields are empty AND location is turned off (RJ-04).
  bool isEmptySearchWithLocationOff({
    required String rawCraving,
    required String rawBudget,
  }) {
    final locationOn = _appState.locationAllowed(_appState.userKey) ?? true;
    return !locationOn && rawCraving.trim().isEmpty && rawBudget.trim().isEmpty;
  }

  // ---- Search & Smart Filters (RJ-05, RJ-06, RJ-08) ----

  /// Upper bound for the Smart Filters price slider.
  /// Capped at the user's budget if one was entered.
  double priceCeiling(double? budget) {
    if (budget != null && budget > 0) return budget;
    return _service.getMaxCatalogPrice();
  }

  /// Filters and sorts meals according to [query] and [filters].
  /// Matches on meal name, establishment name, category, or establishment type;
  /// price <= budget; sorted nearest first (then cheapest first).
  List<Meal> searchMeals({
    required SearchQuery query,
    SearchFilters filters = SearchFilters.empty,
  }) {
    final craving = query.craving.trim().toLowerCase();
    final budget = query.budget;
    final effectiveMaxPrice =
        _effectiveMaxPrice(budget: budget, filterMax: filters.maxPrice);

    final matches = _service.getAllMeals().where((meal) {
      // 1. Craving match: meal name, establishment name, category, or type
      if (craving.isNotEmpty) {
        final inName = meal.name.toLowerCase().contains(craving);
        final inPlaceName = meal.placeName.toLowerCase().contains(craving);
        final inCategory = meal.category.toLowerCase().contains(craving);
        final inType = meal.placeType.toLowerCase().contains(craving);
        if (!inName && !inPlaceName && !inCategory && !inType) return false;
      }

      // 2. Budget & price range
      if (meal.price < filters.minPrice) return false;
      if (effectiveMaxPrice != null && meal.price > effectiveMaxPrice) {
        return false;
      }

      // 3. Smart Filter: food categories
      if (filters.categories.isNotEmpty &&
          !filters.categories.contains(meal.category)) {
        return false;
      }

      // 4. Smart Filter: establishment types
      if (filters.establishmentTypes.isNotEmpty &&
          !filters.establishmentTypes.contains(meal.placeType)) {
        return false;
      }

      return true;
    }).toList();

    matches.sort((a, b) {
      final byDistance = a.distanceMeters.compareTo(b.distanceMeters);
      if (byDistance != 0) return byDistance;
      return a.price.compareTo(b.price);
    });

    return matches;
  }

  /// Finds establishments matching [query.craving] by name or type,
  /// even if the establishment has no meals listed yet.
  List<EstablishmentDetail> searchEstablishments({
    required SearchQuery query,
    SearchFilters filters = SearchFilters.empty,
  }) {
    final craving = query.craving.trim().toLowerCase();
    if (craving.isEmpty) return const [];

    final matches = _service.getAllEstablishments().where((place) {
      final inName = place.name.toLowerCase().contains(craving);
      final inType = place.type.toLowerCase().contains(craving);
      if (!inName && !inType) return false;

      if (filters.establishmentTypes.isNotEmpty &&
          !filters.establishmentTypes.contains(place.type)) {
        return false;
      }

      return true;
    }).toList();

    matches.sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));
    return matches;
  }

  double? _effectiveMaxPrice({double? budget, double? filterMax}) {
    if (budget != null && filterMax != null) {
      return filterMax < budget ? filterMax : budget;
    }
    return filterMax ?? budget;
  }

  // ---- Category Results (RJ-07) ----

  List<Meal> mealsByCategory(String category) {
    final target = category.trim().toLowerCase();
    final matches = _service
        .getAllMeals()
        .where((m) => m.category.toLowerCase() == target)
        .toList();

    matches.sort((a, b) {
      final byDistance = a.distanceMeters.compareTo(b.distanceMeters);
      if (byDistance != 0) return byDistance;
      return a.price.compareTo(b.price);
    });

    return matches;
  }

  // ---- Establishment Details (RJ-09, RJ-10) ----

  EstablishmentDetail? resolveEstablishment(Object? arg) =>
      _service.resolveEstablishment(arg);

  Future<EstablishmentDetail?> fetchEstablishment(Object? arg) =>
      _service.fetchEstablishment(arg);

  List<Meal> menuForPlace(String placeId) => _service.getMenuForPlace(placeId);

  Future<List<Meal>> fetchMenuForPlace(EstablishmentDetail place) =>
      _service.fetchMenuForPlace(place);

  Future<void> refreshCatalog({bool force = false}) =>
      _service.refreshCatalog(force: force);

  // ---- Saved Items (RJ-10, RJ-11, RJ-12) ----

  /// Fetches the current user's saved items from Supabase `saved_items`.
  Future<void> loadSavedItems({bool force = false}) async {
    if (!SearchService.isSupabaseReady) return;

    final userId = _service.currentUserId;
    if (userId == null) {
      _loadedUserId = null;
      _savedVersion.value++;
      notifyListeners();
      return;
    }

    if (!force && _loadedUserId == userId) return;

    _isLoadingSaved = true;
    _savedVersion.value++;
    notifyListeners();

    try {
      final result = await _service.fetchSavedItems();
      _savedMealIdsByUser[userId] = result.mealIds;
      _savedPlaceIdsByUser[userId] = result.placeIds;
      _loadedUserId = userId;
    } finally {
      _isLoadingSaved = false;
      _savedVersion.value++;
      notifyListeners();
    }
  }

  bool isMealSaved(String mealId) =>
      _savedMealIdsByUser[_savedUserKey]?.contains(mealId) ?? false;

  bool isPlaceSaved(String placeId) =>
      _savedPlaceIdsByUser[_savedUserKey]?.contains(placeId) ?? false;

  /// Toggles a meal's saved state and persists to Supabase `saved_items`.
  /// Returns true if saved, false if removed.
  Future<bool> toggleSavedMeal(String mealId) async {
    final key = _savedUserKey;
    final set = _savedMealIdsByUser[key] ??= {};
    final added = set.add(mealId);
    if (!added) set.remove(mealId);
    _savedVersion.value++;
    notifyListeners();

    try {
      if (added) {
        await _service.saveMeal(mealId);
      } else {
        await _service.unsaveMeal(mealId);
      }
      return added;
    } catch (_) {
      if (added) {
        set.remove(mealId);
      } else {
        set.add(mealId);
      }
      _savedVersion.value++;
      notifyListeners();
      rethrow;
    }
  }

  /// Toggles a place's saved state and persists to Supabase `saved_items`.
  /// Returns true if saved, false if removed.
  Future<bool> toggleSavedPlace(String placeId) async {
    final key = _savedUserKey;
    final set = _savedPlaceIdsByUser[key] ??= {};
    final added = set.add(placeId);
    if (!added) set.remove(placeId);
    _savedVersion.value++;
    notifyListeners();

    try {
      if (added) {
        await _service.savePlace(placeId);
      } else {
        await _service.unsavePlace(placeId);
      }
      return added;
    } catch (_) {
      if (added) {
        set.remove(placeId);
      } else {
        set.add(placeId);
      }
      _savedVersion.value++;
      notifyListeners();
      rethrow;
    }
  }

  List<Meal> getSavedMeals() {
    final ids = _savedMealIdsByUser[_savedUserKey] ?? const <String>{};
    return _service.getAllMeals().where((m) => ids.contains(m.id)).toList();
  }

  List<EstablishmentDetail> getSavedPlaces() {
    final ids = _savedPlaceIdsByUser[_savedUserKey] ?? const <String>{};
    return _service.getAllEstablishments().where((e) => ids.contains(e.id)).toList();
  }
}