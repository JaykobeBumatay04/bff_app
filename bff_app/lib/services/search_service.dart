import 'dart:async';

import 'package:bff_app/core/utils/sample_data.dart';
import 'package:bff_app/core/utils/sample_meals.dart';
import 'package:bff_app/services/supabase_client.dart';
import 'package:bff_app/services/auth_service.dart';
import 'package:bff_app/models/nearby_establishment.dart';
import 'package:bff_app/models/establishment_location_model.dart';
import 'package:bff_app/services/location_service.dart';
import 'package:bff_app/core/utils/distance_formatter.dart';
import 'package:bff_app/models/search_models.dart';

/// Data layer for Search, Category, Establishment Details, and Saved screens.
/// Queries Supabase when configured and falls back to sample_meals.dart / sample_data.dart.
class SearchService {
  SearchService._();

  static final SearchService instance = SearchService._();

  static final RegExp _uuidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  static const String _establishmentColumns =
      'id, name, type, address, hours, contact, image_url, rating, '
      'review_count, price_range, lat, lng, is_active';

  static const String _mealColumns =
      'id, establishment_id, name, price, category, image_url, is_available';

  List<EstablishmentDetail>? _supabaseEstablishments;
  List<Meal>? _supabaseMeals;
  final Map<String, EstablishmentDetail> _cachedEstablishmentsById = {};
  final Map<String, Meal> _cachedMealsById = {};
  Future<void>? _catalogLoadFuture;

  static bool get isConfigured => SupabaseConfig.isConfigured;

  /// Whether Supabase has been initialized for this run.
  static bool get isSupabaseReady => isSupabaseInitialized;

  /// Clears cached Supabase establishments and meals so subsequent lookups
  /// reload fresh data (e.g. after an admin approves a submission).
  void invalidateCatalogCache() {
    _supabaseEstablishments = null;
    _supabaseMeals = null;
    _cachedEstablishmentsById.clear();
    _cachedMealsById.clear();
    _catalogLoadFuture = null;
  }

  List<Meal> getAllMeals() {
    final base = _supabaseMeals ?? sampleMeals;
    if (_cachedMealsById.isEmpty) return base;
    final seenIds = {for (final m in base) m.id};
    final extra = _cachedMealsById.values.where((m) => !seenIds.contains(m.id));
    return [...base, ...extra];
  }

  List<EstablishmentDetail> getAllEstablishments() {
    final base = _supabaseEstablishments ?? sampleEstablishments;
    if (_cachedEstablishmentsById.isEmpty) return base;
    final seenIds = {for (final e in base) e.id};
    final extra =
        _cachedEstablishmentsById.values.where((e) => !seenIds.contains(e.id));
    return [...base, ...extra];
  }

  List<String> getCategories() => sampleCategories;

  List<String> getEstablishmentTypes() => sampleEstablishmentTypes;

  /// Returns all meals belonging to a specific establishment.
  List<Meal> getMenuForPlace(String placeId) {
    final target = placeId.trim().toLowerCase();
    if (target.isEmpty) return const [];
    return getAllMeals()
        .where((m) => m.placeId.toLowerCase() == target)
        .toList();
  }

  /// Synchronously resolves an establishment from passed models, cached data, or sample data.
  /// Returns `null` if no matching establishment exists (never defaults).
  EstablishmentDetail? resolveEstablishment(Object? arg) {
    if (arg is EstablishmentDetail) {
      _cacheEstablishment(arg);
      return arg;
    }

    if (arg is NearbyEstablishment) {
      final detail = fromLocationModel(
        arg.establishment,
        distanceMeters: arg.distanceMeters.round(),
        distanceLabel: arg.formattedDistance,
      );
      _cacheEstablishment(detail);
      return detail;
    }

    if (arg is EstablishmentLocationModel) {
      final existing = _findByIdOrName(
        getAllEstablishments(),
        id: arg.id,
        name: arg.name,
      );
      final detail = fromLocationModel(
        arg,
        distanceMeters: existing?.distanceMeters ?? 0,
        distanceLabel: existing?.distanceLabel ?? '',
      );
      _cacheEstablishment(detail);
      return detail;
    }

    if (arg is String) {
      return _findByIdOrName(getAllEstablishments(), id: arg, name: arg);
    }

    if (arg is Place) {
      return _findByIdOrName(getAllEstablishments(), name: arg.name);
    }

    if (arg is Meal) {
      return _findByIdOrName(
        getAllEstablishments(),
        id: arg.placeId,
        name: arg.placeName,
      );
    }

    return null;
  }

  /// Resolves an establishment asynchronously, querying Supabase when available
  /// and falling back to [resolveEstablishment].
  Future<EstablishmentDetail?> fetchEstablishment(Object? arg) async {
    if (arg is EstablishmentDetail ||
        arg is NearbyEstablishment ||
        arg is EstablishmentLocationModel) {
      return resolveEstablishment(arg);
    }

    if (!isConfigured && !isSupabaseInitialized) {
      return resolveEstablishment(arg);
    }

    try {
      if (!isSupabaseInitialized) {
        await initSupabaseIfConfigured();
      }
      if (!isSupabaseInitialized) {
        return resolveEstablishment(arg);
      }

      String? idQuery;
      String? nameQuery;
      int fallbackDistanceMeters = 0;
      String fallbackDistanceLabel = '';

      if (arg is String) {
        final trimmed = arg.trim();
        if (trimmed.isEmpty) return null;
        if (_uuidPattern.hasMatch(trimmed)) {
          idQuery = trimmed;
        } else {
          nameQuery = trimmed;
        }
      } else if (arg is Place) {
        nameQuery = arg.name.trim();
        fallbackDistanceLabel = arg.distance.trim();
      } else if (arg is Meal) {
        if (_uuidPattern.hasMatch(arg.placeId.trim())) {
          idQuery = arg.placeId.trim();
        }
        nameQuery = arg.placeName.trim();
        fallbackDistanceMeters = arg.distanceMeters;
        fallbackDistanceLabel = arg.distanceLabel;
      } else {
        return null;
      }

      // Check cached Supabase rows first.
      if (_supabaseEstablishments != null || _cachedEstablishmentsById.isNotEmpty) {
        final cached = _findByIdOrName(
          [
            ...?_supabaseEstablishments,
            ..._cachedEstablishmentsById.values,
          ],
          id: idQuery,
          name: nameQuery,
        );
        if (cached != null) return cached;
      }

      Map<String, dynamic>? row;
      if (idQuery != null && idQuery.isNotEmpty) {
        final res = await supabase
            .from('establishments')
            .select(_establishmentColumns)
            .eq('id', idQuery)
            .eq('is_active', true)
            .maybeSingle();
        if (res != null) row = Map<String, dynamic>.from(res);
      }

      if (row == null && nameQuery != null && nameQuery.isNotEmpty) {
        final res = await supabase
            .from('establishments')
            .select(_establishmentColumns)
            .ilike('name', nameQuery)
            .eq('is_active', true)
            .limit(1)
            .maybeSingle();
        if (res != null) row = Map<String, dynamic>.from(res);
      }

      if (row != null) {
        final position = await _tryGetCurrentPosition();
        final detail = _fromEstablishmentRow(
          row,
          userPosition: position,
          fallbackDistanceMeters: fallbackDistanceMeters,
          fallbackDistanceLabel: fallbackDistanceLabel,
        );
        if (detail != null) {
          _cacheEstablishment(detail);
          return detail;
        }
      }
    } catch (_) {
      // Fall back to local/sample lookup below.
    }

    return resolveEstablishment(arg);
  }

  /// Fetches available menu items for [place] from Supabase when configured,
  /// falling back to [getMenuForPlace].
  Future<List<Meal>> fetchMenuForPlace(EstablishmentDetail place) async {
    if ((!isConfigured && !isSupabaseInitialized) ||
        !_uuidPattern.hasMatch(place.id.trim())) {
      return getMenuForPlace(place.id);
    }

    try {
      if (!isSupabaseInitialized) {
        await initSupabaseIfConfigured();
      }
      if (!isSupabaseInitialized) {
        return getMenuForPlace(place.id);
      }

      final rows = await supabase
          .from('meals')
          .select(_mealColumns)
          .eq('establishment_id', place.id.trim())
          .eq('is_available', true)
          .order('name', ascending: true);

      final meals = <Meal>[];
      for (final raw in rows) {
        final meal = _fromMealRow(
          Map<String, dynamic>.from(raw),
          place: place,
        );
        if (meal != null) {
          _cachedMealsById[meal.id] = meal;
          meals.add(meal);
        }
      }
      return meals;
    } catch (_) {
      return getMenuForPlace(place.id);
    }
  }

  /// Loads establishments and meals from Supabase when configured.
  /// Leaves sample data intact when Supabase is unconfigured or errors out.
  Future<void> refreshCatalog({bool force = false}) async {
    if (!isConfigured && !isSupabaseInitialized) return;
    if (!force && _supabaseEstablishments != null && _supabaseMeals != null) {
      return;
    }
    if (_catalogLoadFuture != null) {
      return _catalogLoadFuture;
    }

    final future = _loadCatalogFromSupabase();
    _catalogLoadFuture = future;
    try {
      await future;
    } finally {
      if (identical(_catalogLoadFuture, future)) {
        _catalogLoadFuture = null;
      }
    }
  }

  Future<void> _loadCatalogFromSupabase() async {
    try {
      if (!isSupabaseInitialized) {
        await initSupabaseIfConfigured();
      }
      if (!isSupabaseInitialized) return;

      final position = await _tryGetCurrentPosition();
      final estRows = await supabase
          .from('establishments')
          .select(_establishmentColumns)
          .eq('is_active', true)
          .order('name', ascending: true);

      final establishments = <EstablishmentDetail>[];
      final estById = <String, EstablishmentDetail>{};
      for (final raw in estRows) {
        final detail = _fromEstablishmentRow(
          Map<String, dynamic>.from(raw),
          userPosition: position,
        );
        if (detail != null) {
          establishments.add(detail);
          estById[detail.id] = detail;
          _cachedEstablishmentsById[detail.id] = detail;
        }
      }

      final mealRows = await supabase
          .from('meals')
          .select(_mealColumns)
          .eq('is_available', true)
          .order('name', ascending: true);

      final meals = <Meal>[];
      for (final raw in mealRows) {
        final map = Map<String, dynamic>.from(raw);
        final estId = map['establishment_id']?.toString().trim() ?? '';
        final place = estById[estId];
        if (place == null) continue;
        final meal = _fromMealRow(map, place: place);
        if (meal != null) {
          meals.add(meal);
          _cachedMealsById[meal.id] = meal;
        }
      }

      _supabaseEstablishments = establishments;
      _supabaseMeals = meals;
    } catch (_) {
      // Keep existing cache or sample fallback on failure.
    }
  }

  /// Converts a map [EstablishmentLocationModel] into an [EstablishmentDetail].
  EstablishmentDetail fromLocationModel(
    EstablishmentLocationModel model, {
    int distanceMeters = 0,
    String distanceLabel = '',
  }) {
    final hasReviews = model.reviewCount > 0 && model.rating > 0;
    return EstablishmentDetail(
      id: model.id,
      name: model.name,
      type: model.type,
      address: model.address,
      hours: model.hours,
      contact: model.contact,
      distanceMeters: distanceMeters,
      distanceLabel: distanceLabel,
      rating: hasReviews ? model.rating : null,
      reviewCount: model.reviewCount,
      priceRange: model.priceRange,
      imageUrl: model.imageUrl,
      latitude: model.latitude,
      longitude: model.longitude,
    );
  }

  /// Highest meal price in the catalog, used as the default slider ceiling
  /// when the user didn't enter a budget.
  double getMaxCatalogPrice() {
    final meals = getAllMeals();
    if (meals.isEmpty) return 200;
    return meals.map((m) => m.price).reduce((a, b) => a > b ? a : b);
  }

  /// Current signed-in user's Supabase Auth UUID, or null if signed out / offline.
  String? get currentUserId {
    if (!isSupabaseInitialized) return null;
    return AuthService.instance.currentUser?.id ?? supabase.auth.currentUser?.id;
  }

/// Loads the current user's saved meal and establishment IDs from `saved_items`.
  Future<({Set<String> mealIds, Set<String> placeIds})> fetchSavedItems() async {
    final userId = currentUserId;
    if (userId == null) {
      return (mealIds: <String>{}, placeIds: <String>{});
    }

    final rows = await supabase
        .from('saved_items')
        .select()
        .eq('user_id', userId);

    final mealIds = <String>{};
    final placeIds = <String>{};

    for (final row in rows) {
      final mealId = row['meal_id']?.toString().trim();
      final placeId = row['establishment_id']?.toString().trim();
      if (mealId != null && mealId.isNotEmpty) {
        mealIds.add(mealId);
      } else if (placeId != null && placeId.isNotEmpty) {
        placeIds.add(placeId);
      }
    }

    return (mealIds: mealIds, placeIds: placeIds);
  }

  Future<void> saveMeal(String mealId) async {
    final userId = currentUserId;
    if (userId == null || !_uuidPattern.hasMatch(mealId.trim())) return;
    await supabase.from('saved_items').insert({
      'user_id': userId,
      'meal_id': mealId.trim(),
    });
  }

  Future<void> unsaveMeal(String mealId) async {
    final userId = currentUserId;
    if (userId == null || !_uuidPattern.hasMatch(mealId.trim())) return;
    await supabase
        .from('saved_items')
        .delete()
        .eq('user_id', userId)
        .eq('meal_id', mealId.trim());
  }

  Future<void> savePlace(String placeId) async {
    final userId = currentUserId;
    if (userId == null || !_uuidPattern.hasMatch(placeId.trim())) return;
    await supabase.from('saved_items').insert({
      'user_id': userId,
      'establishment_id': placeId.trim(),
    });
  }

 Future<void> unsavePlace(String placeId) async {
    final userId = currentUserId;
    if (userId == null || !_uuidPattern.hasMatch(placeId.trim())) return;
    await supabase
        .from('saved_items')
        .delete()
        .eq('user_id', userId)
        .eq('establishment_id', placeId.trim());
  }

  void _cacheEstablishment(EstablishmentDetail detail) {
    _cachedEstablishmentsById[detail.id] = detail;
  }

  EstablishmentDetail? _findByIdOrName(
    Iterable<EstablishmentDetail> items, {
    String? id,
    String? name,
  }) {
    final idNeedle = id?.trim().toLowerCase() ?? '';
    final nameNeedle = name?.trim().toLowerCase() ?? '';

    if (idNeedle.isNotEmpty) {
      for (final e in items) {
        if (e.id.toLowerCase() == idNeedle) return e;
      }
    }
    if (nameNeedle.isNotEmpty) {
      for (final e in items) {
        if (e.name.toLowerCase() == nameNeedle) return e;
      }
    }
    return null;
  }

  Future<LocationPosition?> _tryGetCurrentPosition() async {
    try {
      return await LocationService.instance.getCurrentPosition();
    } catch (_) {
      return null;
    }
  }

  EstablishmentDetail? _fromEstablishmentRow(
    Map<String, dynamic> row, {
    LocationPosition? userPosition,
    int fallbackDistanceMeters = 0,
    String fallbackDistanceLabel = '',
  }) {
    final id = row['id']?.toString().trim() ?? '';
    final name = row['name']?.toString().trim() ?? '';
    if (id.isEmpty || name.isEmpty) return null;

    final lat = _toDouble(row['lat'] ?? row['latitude']);
    final lng = _toDouble(row['lng'] ?? row['longitude']);
    int distanceMeters = fallbackDistanceMeters;
    String distanceLabel = fallbackDistanceLabel;
    if (userPosition != null &&
        lat != null &&
        lng != null &&
        lat.isFinite &&
        lng.isFinite) {
      final meters = LocationService.distanceBetweenMeters(
        startLatitude: userPosition.latitude,
        startLongitude: userPosition.longitude,
        endLatitude: lat,
        endLongitude: lng,
      );
      distanceMeters = meters.round();
      distanceLabel = formatDistance(meters);
    }

    final rawImage = row['image_url']?.toString().trim();
    final rating = _toDouble(row['rating']) ?? 0.0;
    final reviewCount = _toInt(row['review_count']) ?? 0;

    return EstablishmentDetail(
      id: id,
      name: name,
      type: row['type']?.toString().trim() ?? '',
      address: row['address']?.toString().trim() ?? '',
      hours: row['hours']?.toString().trim() ?? '',
      contact: row['contact']?.toString().trim() ?? '',
      distanceMeters: distanceMeters,
      distanceLabel: distanceLabel,
      rating: (reviewCount > 0 && rating > 0) ? rating : null,
      reviewCount: reviewCount,
      priceRange: row['price_range']?.toString().trim() ?? '',
      imageUrl: (rawImage == null || rawImage.isEmpty) ? null : rawImage,
      latitude: lat,
      longitude: lng,
    );
  }

  Meal? _fromMealRow(
    Map<String, dynamic> row, {
    required EstablishmentDetail place,
  }) {
    final id = row['id']?.toString().trim() ?? '';
    final name = row['name']?.toString().trim() ?? '';
    final price = _toDouble(row['price']);
    if (id.isEmpty || name.isEmpty || price == null) return null;

    final rawImage = row['image_url']?.toString().trim();
    return Meal(
      id: id,
      placeId: place.id,
      placeName: place.name,
      placeType: place.type,
      name: name,
      category: row['category']?.toString().trim() ?? 'Other',
      price: price,
      distanceMeters: place.distanceMeters,
      distanceLabel: place.distanceLabel,
      rating: place.rating,
      imageUrl: (rawImage == null || rawImage.isEmpty) ? null : rawImage,
    );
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
}