import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:bff_app/core/utils/sample_meals.dart';
import 'package:bff_app/services/supabase_client.dart';
import 'package:bff_app/models/establishment_location_model.dart';

/// Error thrown when [MapService] cannot query Supabase.
class MapServiceException implements Exception {
  const MapServiceException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => 'MapServiceException: $message';
}

/// Data service for loading establishment coordinates from `public.establishments`
/// with a sample-data fallback when Supabase is unconfigured or unreachable.
class MapService {
  MapService({this._client});

  static final MapService instance = MapService();

  static const String _selectColumns =
      'id, name, type, address, hours, contact, image_url, rating, '
      'review_count, price_range, lat, lng, is_active';

  static final RegExp _uuidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  static const Map<String, ({double lat, double lng})> _sampleCoordinates = {
    'est_aling_nena': (lat: 14.6076, lng: 120.9870),
    'est_kuyas_silogan': (lat: 14.6126, lng: 120.9888),
    'est_tapa_king': (lat: 14.6042, lng: 120.9986),
  };

  static bool get isConfigured => SupabaseConfig.isConfigured;

  /// Sample establishment locations around Sampaloc / UST used when Supabase
  /// is unconfigured, offline, or errors out.
  static List<EstablishmentLocationModel> get fallbackEstablishments {
    final results = <EstablishmentLocationModel>[];
    for (final est in sampleEstablishments) {
      final coords = _sampleCoordinates[est.id];
      if (coords == null) continue;
      results.add(
        EstablishmentLocationModel(
          id: est.id,
          name: est.name,
          type: est.type,
          address: est.address,
          hours: est.hours,
          contact: est.contact,
          imageUrl: est.imageUrl,
          rating: est.rating ?? 0.0,
          reviewCount: est.reviewCount,
          priceRange: est.priceRange,
          latitude: coords.lat,
          longitude: coords.lng,
          isActive: true,
        ),
      );
    }
    return List.unmodifiable(results);
  }

  /// Looks up a fallback establishment by [id] or [name].
  static EstablishmentLocationModel? findFallback({
    String? id,
    String? name,
  }) {
    final normalizedId = id?.trim().toLowerCase() ?? '';
    final normalizedName = name?.trim().toLowerCase() ?? '';
    final list = fallbackEstablishments;

    if (normalizedId.isNotEmpty) {
      for (final item in list) {
        if (item.id.toLowerCase() == normalizedId) {
          return item;
        }
      }
    }

    if (normalizedName.isNotEmpty) {
      for (final item in list) {
        if (item.name.toLowerCase() == normalizedName) {
          return item;
        }
      }
    }

    return null;
  }

  final SupabaseClient? _client;

  Future<SupabaseClient> _resolveClient() async {
    if (_client != null) return _client;

    if (!isSupabaseInitialized) {
      if (!isConfigured) {
        throw const MapServiceException(
          'Supabase is not configured. Run with SUPABASE_URL and SUPABASE_ANON_KEY.',
        );
      }
      await initSupabaseIfConfigured();
    }

    if (!isSupabaseInitialized) {
      throw const MapServiceException('Supabase client failed to initialize.');
    }

    return supabase;
  }

  /// Fetches active establishments from `public.establishments` with non-null
  /// coordinates, falling back to [fallbackEstablishments] on any error.
  Future<List<EstablishmentLocationModel>> fetchEstablishments() async {
    try {
      final client = await _resolveClient();
      final rows = await client
          .from('establishments')
          .select(_selectColumns)
          .eq('is_active', true)
          .not('lat', 'is', null)
          .not('lng', 'is', null)
          .order('name', ascending: true);

      final results = <EstablishmentLocationModel>[];
      for (final row in rows) {
        final model = EstablishmentLocationModel.tryFromJson(
          Map<String, dynamic>.from(row),
        );
        if (model != null && model.isActive) {
          results.add(model);
        }
      }
      return results;
    } catch (_) {
      return fallbackEstablishments;
    }
  }

  /// Fetches a single active establishment location by [id], falling back to
  /// [fallbackEstablishments] if Supabase is unavailable or unconfigured.
  Future<EstablishmentLocationModel?> fetchEstablishmentById(String id) async {
    final trimmedId = id.trim();
    if (trimmedId.isEmpty) return null;

    if (_uuidPattern.hasMatch(trimmedId)) {
      try {
        final client = await _resolveClient();
        final row = await client
            .from('establishments')
            .select(_selectColumns)
            .eq('id', trimmedId)
            .eq('is_active', true)
            .not('lat', 'is', null)
            .not('lng', 'is', null)
            .maybeSingle();

        if (row != null) {
          final parsed = EstablishmentLocationModel.tryFromJson(
            Map<String, dynamic>.from(row),
          );
          if (parsed != null && parsed.isActive) {
            return parsed;
          }
        }
      } catch (_) {
        // Fall through to sample fallback lookup.
      }
    }

    return findFallback(id: trimmedId, name: trimmedId);
  }

  /// Resolves an establishment by [id] or [name] via Supabase or fallback data.
  Future<EstablishmentLocationModel?> findEstablishment({
    String? id,
    String? name,
  }) async {
    final trimmedId = id?.trim() ?? '';
    final trimmedName = name?.trim() ?? '';
    if (trimmedId.isEmpty && trimmedName.isEmpty) return null;

    if (trimmedId.isNotEmpty && _uuidPattern.hasMatch(trimmedId)) {
      final byId = await fetchEstablishmentById(trimmedId);
      if (byId != null) return byId;
    }

    if (trimmedName.isNotEmpty) {
      try {
        final client = await _resolveClient();
        final row = await client
            .from('establishments')
            .select(_selectColumns)
            .ilike('name', trimmedName)
            .eq('is_active', true)
            .not('lat', 'is', null)
            .not('lng', 'is', null)
            .limit(1)
            .maybeSingle();
        if (row != null) {
          final parsed = EstablishmentLocationModel.tryFromJson(
            Map<String, dynamic>.from(row),
          );
          if (parsed != null && parsed.isActive) {
            return parsed;
          }
        }
      } catch (_) {
        // Fall through to list scan / sample fallback.
      }
    }

    final all = await fetchEstablishments();
    final lowerId = trimmedId.toLowerCase();
    final lowerName = trimmedName.toLowerCase();

    if (lowerId.isNotEmpty) {
      for (final item in all) {
        if (item.id.toLowerCase() == lowerId) return item;
      }
    }
    if (lowerName.isNotEmpty) {
      for (final item in all) {
        if (item.name.toLowerCase() == lowerName) return item;
      }
    }

    return findFallback(id: trimmedId, name: trimmedName);
  }
}

