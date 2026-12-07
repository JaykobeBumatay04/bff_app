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
class NearbyPlacesController extends ChangeNotifier {
  NearbyPlacesController({MapService? mapService, LocationController? locationController})
      : _mapService = mapService ?? MapService.instance,
        _ownsLocationController = locationController == null,
        _locationController = locationController ?? LocationController() {
    _locationController.addListener(_onLocationChanged);
  }

  /// Same point the Map centers on when the user's location is unknown
  /// (`_fallbackCenter` in map_screen.dart).
  static const LocationPosition fallbackPosition = LocationPosition(latitude: 14.6091, longitude: 120.9896);

  static const Duration establishmentsTimeout = Duration(seconds: 3);
  static const Duration locationTimeout = Duration(seconds: 5);

  final MapService _mapService;
  final LocationController _locationController;
  final bool _ownsLocationController;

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

    final results = await Future.wait<Object?>([
      _loadEstablishments(),
      _loadLocation(),
    ]);
    if (_disposed) return;
    _establishments = results[0]! as List<EstablishmentLocationModel>;
    _isLoading = false;
    _rebuild();
  }

  Future<List<EstablishmentLocationModel>> _loadEstablishments() async {
    try {
      return await _mapService.fetchEstablishments().timeout(
            establishmentsTimeout,
            onTimeout: () => MapService.fallbackEstablishments,
          );
    } catch (_) {
      return MapService.fallbackEstablishments;
    }
  }

  Future<void> _loadLocation() async {
    try {
      await _locationController.initialize().timeout(locationTimeout);
    } catch (_) {
      // Timed out or failed: distances use [fallbackPosition] until a real fix arrives.
    }
  }

  LocationPosition get _position => _locationController.currentPosition ?? fallbackPosition;

  void _onLocationChanged() {
    if (_isLoading) return;
    _rebuild();
  }

  void _rebuild() {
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
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _locationController.removeListener(_onLocationChanged);
    if (_ownsLocationController) _locationController.dispose();
    super.dispose();
  }
}
