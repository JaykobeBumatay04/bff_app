import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import 'package:bff_app/services/location_service.dart';

/// Geolocator-backed [LocationProvider] for [LocationService].
class _GeolocatorLocationProvider implements LocationProvider {
  @override
  Future<LocationPermissionStatus> checkPermission() async {
    final permission = await Geolocator.checkPermission();
    return _mapPermission(permission);
  }

  @override
  Future<LocationPermissionStatus> requestPermission() async {
    final permission = await Geolocator.requestPermission();
    return _mapPermission(permission);
  }

  @override
  Future<bool> isLocationServiceEnabled() {
    return Geolocator.isLocationServiceEnabled();
  }

  @override
  Stream<bool> get serviceStatusStream {
    try {
      return Geolocator.getServiceStatusStream()
          .map((status) => status == ServiceStatus.enabled)
          .handleError((Object _) {});
    } catch (_) {
      return const Stream<bool>.empty();
    }
  }

  @override
  Future<LocationPosition?> getCurrentPosition() async {
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      return _mapPosition(position);
    } catch (_) {
      return null;
    }
  }

  @override
  Stream<LocationPosition> getPositionStream({
    Duration interval = const Duration(seconds: 5),
    double distanceFilterMeters = 10,
  }) {
    try {
      return Geolocator.getPositionStream(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: distanceFilterMeters.round(),
        ),
      ).map(_mapPosition).handleError((Object _) {});
    } catch (_) {
      return const Stream<LocationPosition>.empty();
    }
  }

  static LocationPermissionStatus _mapPermission(LocationPermission permission) {
    return switch (permission) {
      LocationPermission.always ||
      LocationPermission.whileInUse =>
        LocationPermissionStatus.granted,
      LocationPermission.denied => LocationPermissionStatus.denied,
      LocationPermission.deniedForever =>
        LocationPermissionStatus.deniedForever,
      LocationPermission.unableToDetermine => LocationPermissionStatus.unknown,
    };
  }

  static LocationPosition _mapPosition(Position position) {
    return LocationPosition(
      latitude: position.latitude,
      longitude: position.longitude,
      accuracyMeters: position.accuracy,
      timestamp: position.timestamp,
    );
  }
}

/// Manages device location permission, hardware GPS state, and position stream.
class LocationController extends ChangeNotifier with WidgetsBindingObserver {
  LocationController({
    LocationService? locationService,
    bool useGeolocatorProvider = true,
  }) : _locationService = locationService ?? LocationService.instance {
    if (locationService == null && useGeolocatorProvider) {
      _locationService.configureProvider(_GeolocatorLocationProvider());
    }
    WidgetsBinding.instance.addObserver(this);
  }

  final LocationService _locationService;

  LocationPermissionStatus _permissionStatus =
      LocationPermissionStatus.unknown;
  bool _isServiceEnabled = false;
  LocationPosition? _currentPosition;
  bool _isLoading = false;
  String? _errorMessage;
  bool _awaitingSettingsReturn = false;
  bool _disposed = false;

  StreamSubscription<bool>? _serviceSubscription;
  StreamSubscription<LocationPosition>? _positionSubscription;

  LocationPermissionStatus get permissionStatus => _permissionStatus;
  bool get isServiceEnabled => _isServiceEnabled;
  bool get isGpsEnabled => _isServiceEnabled;
  LocationPosition? get currentPosition => _currentPosition;
  LatLng? get currentLatLng => _currentPosition == null
      ? null
      : LatLng(_currentPosition!.latitude, _currentPosition!.longitude);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  bool get hasPermission =>
      _permissionStatus == LocationPermissionStatus.granted;
  bool get isLocationAvailable => hasPermission && _isServiceEnabled;
  bool get isLocationDisabled => !isLocationAvailable;

  /// Checks permission and GPS status, requests permission if undetermined,
  /// and starts listening to hardware and position updates.
  Future<void> initialize() async {
    _setLoading(true);
    _errorMessage = null;
    try {
      await _syncStatus();
      if (_permissionStatus == LocationPermissionStatus.denied ||
          _permissionStatus == LocationPermissionStatus.unknown) {
        _permissionStatus = await _locationService.requestPermission();
      }
      _startServiceStatusListener();
      if (isLocationAvailable) {
        await _loadPositionAndStartStream();
      } else {
        await _stopPositionStream();
      }
    } catch (e) {
      _errorMessage = 'Unable to read device location status.';
    } finally {
      _setLoading(false);
    }
  }

  /// Re-checks permission and hardware GPS status without forcing a prompt.
  Future<void> refreshStatus() async {
    _errorMessage = null;
    try {
      await _syncStatus();
      _startServiceStatusListener();
      if (isLocationAvailable) {
        await _loadPositionAndStartStream();
      } else {
        await _stopPositionStream();
        _notifySafe();
      }
    } catch (e) {
      _errorMessage = 'Unable to refresh location status.';
      _notifySafe();
    }
  }

  /// Explicitly requests location permission and starts tracking if granted.
  Future<LocationPermissionStatus> requestPermission() async {
    _setLoading(true);
    _errorMessage = null;
    try {
      _permissionStatus = await _locationService.requestPermission();
      _isServiceEnabled = await _locationService.isLocationServiceEnabled();
      if (isLocationAvailable) {
        await _loadPositionAndStartStream();
      } else {
        await _stopPositionStream();
      }
    } catch (e) {
      _errorMessage = 'Unable to request location permission.';
    } finally {
      _setLoading(false);
    }
    return _permissionStatus;
  }

  /// Fetches a fresh position fix if location is currently available.
  Future<void> refreshCurrentPosition() async {
    if (!isLocationAvailable) return;
    try {
      final position = await _locationService.getCurrentPosition();
      if (position != null) {
        _currentPosition = position;
        _notifySafe();
      }
    } catch (_) {
      _errorMessage = 'Unable to determine your current location.';
      _notifySafe();
    }
  }

  /// Opens the device location settings screen and re-checks status on return.
  Future<bool> openLocationSettings() async {
    _awaitingSettingsReturn = true;
    var opened = false;
    try {
      opened = await Geolocator.openLocationSettings();
    } catch (_) {
      opened = false;
    }
    await refreshStatus();
    return opened;
  }

  /// Opens the app permissions settings screen and re-checks status on return.
  Future<bool> openAppSettings() async {
    _awaitingSettingsReturn = true;
    var opened = false;
    try {
      opened = await Geolocator.openAppSettings();
    } catch (_) {
      opened = false;
    }
    await refreshStatus();
    return opened;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _awaitingSettingsReturn) {
      _awaitingSettingsReturn = false;
      unawaited(refreshStatus());
    }
  }

  Future<void> _syncStatus() async {
    final availability = await _locationService.getAvailability();
    _permissionStatus = availability.permission;
    _isServiceEnabled = availability.isServiceEnabled;
  }

  void _startServiceStatusListener() {
    if (_serviceSubscription != null) return;
    _serviceSubscription = _locationService.serviceStatusStream.listen(
      (enabled) {
        if (_isServiceEnabled == enabled) return;
        _isServiceEnabled = enabled;
        if (isLocationAvailable) {
          unawaited(_loadPositionAndStartStream());
        } else {
          unawaited(_stopPositionStream());
          _notifySafe();
        }
      },
      onError: (_) {},
    );
  }

  Future<void> _loadPositionAndStartStream() async {
    final position = await _locationService.getCurrentPosition();
    if (position != null) {
      _currentPosition = position;
    }
    _startPositionStream();
    _notifySafe();
  }

  void _startPositionStream() {
    if (_positionSubscription != null) return;
    _positionSubscription = _locationService
        .getPositionStream(
          interval: const Duration(seconds: 5),
          distanceFilterMeters: 10,
        )
        .listen(
          (position) {
            _currentPosition = position;
            _notifySafe();
          },
          onError: (_) {},
        );
  }

  Future<void> _stopPositionStream() async {
    await _positionSubscription?.cancel();
    _positionSubscription = null;
  }

  void _setLoading(bool loading) {
    if (_isLoading == loading) return;
    _isLoading = loading;
    _notifySafe();
  }

  void _notifySafe() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_serviceSubscription?.cancel());
    unawaited(_positionSubscription?.cancel());
    super.dispose();
  }
}
