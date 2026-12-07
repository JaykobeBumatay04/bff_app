import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:latlong2/latlong.dart';

import '../models/establishment_location_model.dart';
import '../services/location_service.dart';
import '../services/map_service.dart';
import '../utils/distance_formatter.dart';
import 'location_controller.dart';

/// Establishment paired with its computed distance from the user.
class NearbyEstablishment {
  const NearbyEstablishment({
    required this.establishment,
    required this.distanceMeters,
    required this.formattedDistance,
  });

  final EstablishmentLocationModel establishment;
  final double distanceMeters;
  final String formattedDistance;

  LatLng get latLng => LatLng(establishment.latitude, establishment.longitude);
}

/// Manages map establishments, 2 km proximity filtering, sorting, and pin selection.
class MapController extends ChangeNotifier {
  MapController({
    required this._mapService,
    required this._locationController,
  }) {
    _locationController.addListener(_onLocationChanged);
  }

  /// Maximum distance from the user for nearby map results.
  static const double nearbyRadiusMeters = 2000.0;

  final MapService _mapService;
  final LocationController _locationController;

  List<EstablishmentLocationModel> _allEstablishments = const [];
  List<NearbyEstablishment> _nearbyEstablishments = const [];
  NearbyEstablishment? _selectedEstablishment;
  String _searchQuery = '';
  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _errorMessage;
  bool _disposed = false;

  List<EstablishmentLocationModel> get allEstablishments =>
      List.unmodifiable(_allEstablishments);

  /// Establishments within 2 km of the user's current location, nearest first.
  List<NearbyEstablishment> get nearbyEstablishments =>
      List.unmodifiable(_nearbyEstablishments);

  NearbyEstablishment? get selectedEstablishment => _selectedEstablishment;
  bool get hasSelection => _selectedEstablishment != null;
  String get searchQuery => _searchQuery;
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  String? get errorMessage => _errorMessage;

  /// True when establishments loaded, location is known, and zero fall within 2 km.
  bool get isEmptyNearby =>
      !_isLoading &&
      _hasLoaded &&
      _errorMessage == null &&
      _locationController.currentPosition != null &&
      _nearbyEstablishments.isEmpty;

  /// Loads active establishments from [MapService] and applies nearby filtering.
  Future<void> loadEstablishments() async {
    if (_disposed) return;
    _isLoading = true;
    _errorMessage = null;
    _notifySafe();

    try {
      final loaded = await _mapService.fetchEstablishments();
      if (_disposed) return;
      _allEstablishments = loaded;
      _hasLoaded = true;
      _rebuildNearbyEstablishments();
    } on MapServiceException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Failed to load nearby places.';
    } finally {
      _isLoading = false;
      _notifySafe();
    }
  }

  /// Selects a pin for preview display.
  void selectEstablishment(NearbyEstablishment item) {
    if (_disposed) return;
    if (_selectedEstablishment?.establishment.id == item.establishment.id) {
      return;
    }
    _selectedEstablishment = item;
    _notifySafe();
  }

  /// Selects a nearby establishment pin by its [id].
  void selectEstablishmentById(String id) {
    for (final item in _nearbyEstablishments) {
      if (item.establishment.id == id) {
        selectEstablishment(item);
        return;
      }
    }
  }

  /// Clears the currently selected pin preview.
  void clearSelection() {
    if (_disposed || _selectedEstablishment == null) return;
    _selectedEstablishment = null;
    _notifySafe();
  }

  /// Filters nearby establishments by name or address within the 2 km radius.
  void setSearchQuery(String query) {
    if (_disposed) return;
    final normalized = query.trim();
    if (_searchQuery == normalized) return;
    _searchQuery = normalized;
    _rebuildNearbyEstablishments();
    _notifySafe();
  }

  /// Formats the distance from the current user position to [establishment].
  String? formattedDistanceFor(EstablishmentLocationModel establishment) {
    final position = _locationController.currentPosition;
    if (position == null) return null;

    final meters = LocationService.distanceBetweenMeters(
      startLatitude: position.latitude,
      startLongitude: position.longitude,
      endLatitude: establishment.latitude,
      endLongitude: establishment.longitude,
    );
    return formatDistance(meters);
  }

  void _onLocationChanged() {
    if (_disposed) return;
    _rebuildNearbyEstablishments();
    _notifySafe();
  }

  void _rebuildNearbyEstablishments() {
    final position = _locationController.currentPosition;
    if (position == null || !_locationController.isLocationAvailable) {
      _nearbyEstablishments = const [];
      _selectedEstablishment = null;
      return;
    }

    final queryLower = _searchQuery.toLowerCase();
    final filtered = <NearbyEstablishment>[];

    for (final establishment in _allEstablishments) {
      if (queryLower.isNotEmpty) {
        final nameMatch = establishment.name.toLowerCase().contains(queryLower);
        final addressMatch =
            establishment.address.toLowerCase().contains(queryLower);
        if (!nameMatch && !addressMatch) continue;
      }

      final meters = LocationService.distanceBetweenMeters(
        startLatitude: position.latitude,
        startLongitude: position.longitude,
        endLatitude: establishment.latitude,
        endLongitude: establishment.longitude,
      );

      if (meters <= nearbyRadiusMeters) {
        filtered.add(
          NearbyEstablishment(
            establishment: establishment,
            distanceMeters: meters,
            formattedDistance: formatDistance(meters),
          ),
        );
      }
    }

    filtered.sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));
    _nearbyEstablishments = filtered;

    if (_selectedEstablishment != null) {
      final selectedId = _selectedEstablishment!.establishment.id;
      NearbyEstablishment? updatedSelection;
      for (final item in filtered) {
        if (item.establishment.id == selectedId) {
          updatedSelection = item;
          break;
        }
      }
      _selectedEstablishment = updatedSelection;
    }
  }

  bool get _isInBuildPhase {
    try {
      return SchedulerBinding.instance.schedulerPhase ==
          SchedulerPhase.persistentCallbacks;
    } catch (_) {
      return false;
    }
  }

  void _notifySafe() {
    if (_disposed) return;
    if (_isInBuildPhase) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (!_disposed) {
          notifyListeners();
        }
      });
      return;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _locationController.removeListener(_onLocationChanged);
    super.dispose();
  }
}
