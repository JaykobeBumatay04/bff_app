import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../data/supabase_client.dart';
import '../models/establishment_location_model.dart';

/// Error thrown when [MapService] cannot query Supabase.
class MapServiceException implements Exception {
  const MapServiceException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => 'MapServiceException: $message';
}

/// Data service for loading establishment coordinates from Supabase.
class MapService {
  MapService({this._client});

  static final MapService instance = MapService();

  static const String _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String _supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get isConfigured =>
      _supabaseUrl.isNotEmpty && _supabaseAnonKey.isNotEmpty;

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

  /// Fetches active establishments that have valid coordinates for map pins.
  Future<List<EstablishmentLocationModel>> fetchEstablishments() async {
    final client = await _resolveClient();
    try {
      final rows = await client
          .from('establishments')
          .select('id, name, address, image_url, lat, lng')
          .eq('is_active', true)
          .not('lat', 'is', null)
          .not('lng', 'is', null)
          .order('name', ascending: true);

      final results = <EstablishmentLocationModel>[];
      for (final row in rows) {
        final model = EstablishmentLocationModel.tryFromJson(
          Map<String, dynamic>.from(row),
        );
        if (model != null) {
          results.add(model);
        }
      }
      return results;
    } on PostgrestException catch (e) {
      throw MapServiceException(
        'Failed to load map establishments: ${e.message}',
        cause: e,
      );
    } catch (e) {
      if (e is MapServiceException) rethrow;
      throw MapServiceException(
        'Unexpected error loading map establishments.',
        cause: e,
      );
    }
  }

  /// Fetches a single active establishment location by [id], or `null` if absent.
  Future<EstablishmentLocationModel?> fetchEstablishmentById(String id) async {
    final trimmedId = id.trim();
    if (trimmedId.isEmpty) return null;

    final client = await _resolveClient();
    try {
      final row = await client
          .from('establishments')
          .select('id, name, address, image_url, lat, lng')
          .eq('id', trimmedId)
          .eq('is_active', true)
          .maybeSingle();

      if (row == null) return null;
      return EstablishmentLocationModel.tryFromJson(
        Map<String, dynamic>.from(row),
      );
    } on PostgrestException catch (e) {
      throw MapServiceException(
        'Failed to load establishment location: ${e.message}',
        cause: e,
      );
    } catch (e) {
      if (e is MapServiceException) rethrow;
      throw MapServiceException(
        'Unexpected error loading establishment location.',
        cause: e,
      );
    }
  }
}

