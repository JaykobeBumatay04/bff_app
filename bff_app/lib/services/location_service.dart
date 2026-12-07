import 'dart:async';
import 'dart:math' as math;

import 'package:bff_app/controllers/app_state.dart';

/// App-level and device-level location permission state.
enum LocationPermissionStatus {
  granted,
  denied,
  deniedForever,
  unknown,
}

/// Snapshot of the user's geographic position.
class LocationPosition {
  const LocationPosition({
    required this.latitude,
    required this.longitude,
    this.accuracyMeters,
    this.timestamp,
  });

  final double latitude;
  final double longitude;
  final double? accuracyMeters;
  final DateTime? timestamp;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is LocationPosition &&
        other.latitude == latitude &&
        other.longitude == longitude &&
        other.accuracyMeters == accuracyMeters &&
        other.timestamp == timestamp;
  }

  @override
  int get hashCode =>
      Object.hash(latitude, longitude, accuracyMeters, timestamp);

  @override
  String toString() {
    return 'LocationPosition('
        'latitude: $latitude, '
        'longitude: $longitude, '
        'accuracyMeters: $accuracyMeters, '
        'timestamp: $timestamp'
        ')';
  }
}

/// Thrown by [LocationProvider.getCurrentPosition] when the browser or OS
/// refused location access. Timeouts and other failures are not this: they
/// mean "no fix right now", never "location is off".
class LocationPermissionDeniedException implements Exception {
  const LocationPermissionDeniedException({this.permanent = false});

  /// True when the user can only undo it from settings.
  final bool permanent;

  @override
  String toString() => 'LocationPermissionDeniedException(permanent: $permanent)';
}

/// Combined permission and hardware GPS status snapshot.
class LocationAvailability {
  const LocationAvailability({
    required this.permission,
    required this.isServiceEnabled,
  });

  final LocationPermissionStatus permission;
  final bool isServiceEnabled;

  bool get canAccessLocation =>
      permission == LocationPermissionStatus.granted && isServiceEnabled;
}

/// Abstraction for native/plugin location backends (e.g. geolocator).
abstract class LocationProvider {
  Future<LocationPermissionStatus> checkPermission();
  Future<LocationPermissionStatus> requestPermission();
  Future<bool> isLocationServiceEnabled();
  Stream<bool> get serviceStatusStream;

  /// Returns a fix, or null when none is available right now. Throws
  /// [LocationPermissionDeniedException] only when access was refused.
  Future<LocationPosition?> getCurrentPosition();
  Stream<LocationPosition> getPositionStream({
    Duration interval = const Duration(seconds: 5),
    double distanceFilterMeters = 10,
  });
}

/// Default provider backed by [AppState] until a GPS plugin is wired.
class _AppStateLocationProvider implements LocationProvider {
  _AppStateLocationProvider(this._appState);

  final AppState _appState;
  final StreamController<bool> _serviceController =
      StreamController<bool>.broadcast();
  final StreamController<LocationPosition> _positionController =
      StreamController<LocationPosition>.broadcast();

  bool _serviceEnabled = true;
  LocationPosition? _lastKnownPosition;

  @override
  Future<LocationPermissionStatus> checkPermission() async {
    final allowed = _appState.locationAllowed(_appState.userKey);
    return switch (allowed) {
      true => LocationPermissionStatus.granted,
      false => LocationPermissionStatus.denied,
      null => LocationPermissionStatus.unknown,
    };
  }

  @override
  Future<LocationPermissionStatus> requestPermission() async {
    return checkPermission();
  }

  @override
  Future<bool> isLocationServiceEnabled() async => _serviceEnabled;

  @override
  Stream<bool> get serviceStatusStream => _serviceController.stream;

  @override
  Future<LocationPosition?> getCurrentPosition() async {
    if (!await isLocationServiceEnabled()) return null;
    if (await checkPermission() != LocationPermissionStatus.granted) {
      return null;
    }
    return _lastKnownPosition;
  }

  @override
  Stream<LocationPosition> getPositionStream({
    Duration interval = const Duration(seconds: 5),
    double distanceFilterMeters = 10,
  }) {
    return _positionController.stream;
  }

  void setServiceEnabled(bool enabled) {
    if (_serviceEnabled == enabled) return;
    _serviceEnabled = enabled;
    _serviceController.add(enabled);
  }

  void updatePosition(LocationPosition position) {
    _lastKnownPosition = position;
    _positionController.add(position);
  }

  void dispose() {
    _serviceController.close();
    _positionController.close();
  }
}

/// Provides location permission status, hardware GPS status, and position updates.
class LocationService {
  LocationService({
    LocationProvider? provider,
    AppState? appState,
  }) : _appState = appState ?? AppState.instance {
    _defaultProvider = _AppStateLocationProvider(_appState);
    _provider = provider ?? _defaultProvider;
  }

  static final LocationService instance = LocationService();

  static const double _earthRadiusMeters = 6371000.0;

  final AppState _appState;
  late final _AppStateLocationProvider _defaultProvider;
  late LocationProvider _provider;

  /// Replaces the active [LocationProvider] (for example with a plugin-backed provider).
  void configureProvider(LocationProvider provider) {
    _provider = provider;
  }

  /// Checks current location permission status.
  ///
  /// Informational only. On the web (Safari especially) the Permissions API
  /// reports "prompt"/unsupported even after the user allowed location, so
  /// this must never be used to turn location off, and it never touches the
  /// user's answer to the in-app location dialog.
  Future<LocationPermissionStatus> checkPermission() => _provider.checkPermission();

  /// Requests location permission from the active provider. Like
  /// [checkPermission], it doesn't change the user's in-app answer.
  Future<LocationPermissionStatus> requestPermission() => _provider.requestPermission();

  /// Checks whether device hardware GPS / location services are turned on.
  Future<bool> isLocationServiceEnabled() {
    return _provider.isLocationServiceEnabled();
  }

  /// Emits hardware GPS / location service status changes when supported.
  Stream<bool> get serviceStatusStream => _provider.serviceStatusStream;

  /// Returns both permission status and hardware GPS availability together.
  Future<LocationAvailability> getAvailability() async {
    final permission = await checkPermission();
    final isServiceEnabled = await isLocationServiceEnabled();
    return LocationAvailability(
      permission: permission,
      isServiceEnabled: isServiceEnabled,
    );
  }

  /// Fetches the user's current position. Not gated on [checkPermission]:
  /// the provider asks for permission itself where needed, and its result
  /// (a fix, null, or [LocationPermissionDeniedException]) is the truth.
  Future<LocationPosition?> getCurrentPosition() => _provider.getCurrentPosition();

  /// Subscribes to live position updates from the active provider.
  Stream<LocationPosition> getPositionStream({
    Duration interval = const Duration(seconds: 5),
    double distanceFilterMeters = 10,
  }) {
    return _provider.getPositionStream(
      interval: interval,
      distanceFilterMeters: distanceFilterMeters,
    );
  }

  /// Updates the default provider's hardware GPS flag (useful before a plugin is wired or in tests).
  void setDefaultServiceEnabled(bool enabled) {
    _defaultProvider.setServiceEnabled(enabled);
  }

  /// Emits a position into the default provider (useful before a plugin is wired or in tests).
  void emitDefaultPosition(LocationPosition position) {
    _defaultProvider.updatePosition(position);
  }

  /// Computes great-circle distance in meters using the Haversine formula.
  static double distanceBetweenMeters({
    required double startLatitude,
    required double startLongitude,
    required double endLatitude,
    required double endLongitude,
  }) {
    final dLat = _degreesToRadians(endLatitude - startLatitude);
    final dLng = _degreesToRadians(endLongitude - startLongitude);
    final lat1Rad = _degreesToRadians(startLatitude);
    final lat2Rad = _degreesToRadians(endLatitude);

    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(lat1Rad) *
            math.cos(lat2Rad) *
            math.pow(math.sin(dLng / 2), 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return _earthRadiusMeters * c;
  }

  static double _degreesToRadians(double degrees) => degrees * math.pi / 180.0;
}

