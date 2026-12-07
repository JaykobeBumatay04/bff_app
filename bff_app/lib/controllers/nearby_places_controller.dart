import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:bff_app/controllers/location_controller.dart';
import 'package:bff_app/controllers/map_controller.dart';
import 'package:bff_app/models/nearby_establishment.dart';
import 'package:bff_app/models/establishment_location_model.dart';
import 'package:bff_app/services/location_service.dart';
import 'package:bff_app/services/map_service.dart';
import 'package:bff_app/core/utils/distance_formatter.dart';

/// Home's "Nearby places" list (KB-06), built from the same data, location
/// source, distance math and formatting as the Map.
///
/// Owned by the Home screen: create it in initState, call [load] once the
/// user has allowed location, and dispose it with the screen.
///
/// Uses the session-wide [LocationController.instance] and keeps the last
/// establishments list for the session, so coming back to Home shows the
/// previous nearby list at once instead of starting over.
class NearbyPlacesController extends ChangeNotifier {
  NearbyPlacesController({MapService? mapService, LocationController? locationController})
      : _mapService = mapService ?? MapService.instance,
        _locationController = locationController ?? LocationController.instance {
    _locationController.addListener(_onLocationChanged);
    final cached = _sessionEstablishments;
    if (cached != null) {
      _establishments = cached;
      _isLoading = false;
      _rebuild(notify: false);
    }
  }

  /// Establishments loaded earlier this session (null until the first load).
  static List<EstablishmentLocationModel>? _sessionEstablishments;

  /// Forgets the session's establishments (tests, or after logout).
  @visibleForTesting
  static void resetSessionCache() => _sessionEstablishments = null;

  /// Same point the Map centers on when the user's location is unknown
  /// (`_fallbackCenter` in map_screen.dart).
  static const LocationPosition fallbackPosition = LocationPosition(latitude: 14.6091, longitude: 120.9896);

  static const Duration establishmentsTimeout = Duration(seconds: 3);
  static const Duration locationTimeout = Duration(seconds: 5);

  final MapService _mapService;
  final LocationController _locationController;

  List<EstablishmentLocationModel> _establishments = const [];
  List<NearbyEstablishment> _nearby = const [];
  bool _started = false;
  bool _isLoading = true;
  bool _disposed = false;

  /// True until both establishments and a position (real or fallback) are known.
  bool get isLoading => _isLoading;

  /// Establishments within 2 km, nearest first.
  List<NearbyEstablishment> get nearby => _nearby;

  /// Loads establishments and the user's position in parallel. Safe to call
  /// more than once; only the first call does anything.
  Future<void> load() async {
    if (_started) return;
    _started = true;

    final cached = _sessionEstablishments;
    if (cached != null) {
      // Already showing the last list: refresh quietly, keep it on failure.
      _rebuild();
      unawaited(_loadLocation());
      final fresh = await _loadEstablishments(fallback: cached);
      if (_disposed) return;
      _establishments = _sessionEstablishments = fresh;
      _rebuild();
      return;
    }

    final results = await Future.wait<Object?>([
      _loadEstablishments(fallback: MapService.fallbackEstablishments),
      _loadLocation(),
    ]);
    if (_disposed) return;
    _establishments = _sessionEstablishments = results[0]! as List<EstablishmentLocationModel>;
    _isLoading = false;
    _rebuild();
  }

  Future<List<EstablishmentLocationModel>> _loadEstablishments({
    required List<EstablishmentLocationModel> fallback,
  }) async {
    try {
      return await _mapService.fetchEstablishments().timeout(
            establishmentsTimeout,
            onTimeout: () => fallback,
          );
    } catch (_) {
      return fallback;
    }
  }

  /// Waits up to [locationTimeout] for a position. Returns at once when the
  /// session already has one.
  Future<void> _loadLocation() async {
    final done = Completer<void>();
    final timer = Timer(locationTimeout, () {
      if (!done.isCompleted) done.complete();
    });
    unawaited(_locationController.initialize().catchError((Object _) {}).whenComplete(() {
      timer.cancel();
      if (!done.isCompleted) done.complete();
    }));
    // Timed out or failed: distances use [fallbackPosition] until a real fix
    // arrives; the last real position is never dropped.
    await done.future;
  }

  LocationPosition get _position => _locationController.currentPosition ?? fallbackPosition;

  void _onLocationChanged() {
    if (_isLoading) return;
    _rebuild();
  }

  void _rebuild({bool notify = true}) {
    final position = _position;
    final list = <NearbyEstablishment>[];
    for (final establishment in _establishments) {
      final meters = LocationService.distanceBetweenMeters(
        startLatitude: position.latitude,
        startLongitude: position.longitude,
        endLatitude: establishment.latitude,
        endLongitude: establishment.longitude,
      );
      if (meters > MapController.nearbyRadiusMeters) continue;
      list.add(NearbyEstablishment(
        establishment: establishment,
        distanceMeters: meters,
        formattedDistance: formatDistance(meters),
      ));
    }
    list.sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));
    _nearby = List.unmodifiable(list);
    if (notify && !_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _locationController.removeListener(_onLocationChanged);
    super.dispose();
  }
}
