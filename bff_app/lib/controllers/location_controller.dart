import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import 'package:bff_app/services/location_service.dart';

/// Geolocator-backed [LocationProvider] for [LocationService].
class _GeolocatorLocationProvider implements LocationProvider {
  /// Upper bound handed to the browser / OS so a fix request never hangs
  /// forever. [LocationController] stops waiting much sooner; a fix that
  /// arrives late is still used.
  static const Duration _fixTimeLimit = Duration(seconds: 30);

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
    // Native permission checks are reliable and getCurrentPosition doesn't
    // prompt there, so ask first. On the web the Permissions API is not
    // reliable (Safari reports "prompt" after the user allowed), and
    // geolocator_web's requestPermission maps a slow-GPS timeout to
    // "deniedForever"; getCurrentPosition itself prompts when needed, so
    // just call it and trust its outcome.
    if (!kIsWeb) {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        throw const LocationPermissionDeniedException();
      }
      if (permission == LocationPermission.deniedForever) {
        throw const LocationPermissionDeniedException(permanent: true);
      }
    }
    try {
      final position = await Geolocator.getCurrentPosition(locationSettings: _settings());
      return _mapPosition(position);
    } on PermissionDeniedException {
      throw const LocationPermissionDeniedException();
    } catch (_) {
      // Timeout, position unavailable, GPS off: no fix right now.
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
        locationSettings: _settings(distanceFilter: distanceFilterMeters.round(), timeLimit: null),
      ).map(_mapPosition).handleError((Object _) {});
    } catch (_) {
      return const Stream<LocationPosition>.empty();
    }
  }

  static LocationSettings _settings({int distanceFilter = 0, Duration? timeLimit = _fixTimeLimit}) {
    if (kIsWeb) {
      // A recent cached fix is fine and much faster on phones.
      return WebSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: distanceFilter,
        timeLimit: timeLimit,
        maximumAge: const Duration(minutes: 1),
      );
    }
    return LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: distanceFilter,
      timeLimit: timeLimit,
    );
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

/// Device location for the whole session: the last position, whether the
/// browser / OS refused access, and the live position stream.
///
/// Screens share [instance], so the position found on Home is reused by the
/// Map and when coming back to Home; nothing is re-checked on return or on
/// app resume. Rules:
/// - Only a [LocationPermissionDeniedException] from getCurrentPosition
///   counts as "denied", and only while no position was ever found.
/// - A timeout or error never clears the last position.
class LocationController extends ChangeNotifier with WidgetsBindingObserver {
  LocationController({
    LocationService? locationService,
    bool useGeolocatorProvider = true,
    this.positionTimeout = defaultPositionTimeout,
  }) : _locationService = locationService ?? LocationService.instance {
    if (locationService == null && useGeolocatorProvider) {
      _locationService.configureProvider(_GeolocatorLocationProvider());
    }
    WidgetsBinding.instance.addObserver(this);
  }

  static LocationController? _instance;

  /// The session-wide controller used by Home and the Map.
  static LocationController get instance => _instance ??= LocationController();

  /// Replaces [instance] (pass null to drop it so the next read creates a
  /// fresh one).
  @visibleForTesting
  static set debugInstance(LocationController? controller) => _instance = controller;

  /// How long to wait for a fix before giving up for now. A fix that comes
  /// later is still used.
  static const Duration defaultPositionTimeout = Duration(seconds: 15);

  final LocationService _locationService;
  final Duration positionTimeout;

  LocationPermissionStatus _permissionStatus =
      LocationPermissionStatus.unknown;
  bool _isServiceEnabled = true;
  LocationPosition? _currentPosition;
  bool _accessDenied = false;
  bool _isLoading = false;
  String? _errorMessage;
  bool _awaitingSettingsReturn = false;
  bool _disposed = false;
  Future<void>? _inFlight;

  StreamSubscription<bool>? _serviceSubscription;
  StreamSubscription<LocationPosition>? _positionSubscription;

  LocationPermissionStatus get permissionStatus => _permissionStatus;
  bool get isServiceEnabled => _isServiceEnabled;
  bool get isGpsEnabled => _isServiceEnabled;

  /// The last known position this session. Never cleared by a failed refresh.
  LocationPosition? get currentPosition => _currentPosition;
  LatLng? get currentLatLng => _currentPosition == null
      ? null
      : LatLng(_currentPosition!.latitude, _currentPosition!.longitude);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  bool get hasPosition => _currentPosition != null;

  bool get hasPermission =>
      _permissionStatus == LocationPermissionStatus.granted;

  /// True only when getCurrentPosition was refused and no position was found
  /// this session. The one device-side reason to show "Location off".
  bool get isAccessDenied => _accessDenied && _currentPosition == null;

  /// Off only when access was refused (with no position yet) or GPS is off
  /// before any fix. A slow or failed fix is not "off".
  bool get isLocationAvailable =>
      _currentPosition != null || (!isAccessDenied && _isServiceEnabled);
  bool get isLocationDisabled => !isLocationAvailable;

  /// Gets a first position and starts live updates. Once a position is
  /// known this returns at once and reuses it (no permission re-check).
  /// Concurrent calls share one request.
  Future<void> initialize() {
    _startServiceStatusListener();
    if (_currentPosition != null) {
      _startPositionStream();
      return Future.value();
    }
    return _acquire();
  }

  /// Re-checks after returning from settings. Keeps the last position.
  Future<void> refreshStatus() async {
    _errorMessage = null;
    if (_currentPosition != null) {
      await refreshCurrentPosition();
      return;
    }
    _accessDenied = false;
    await _acquire();
  }

  /// Explicitly asks for location again (e.g. "Allow location" button, or
  /// the user said yes in our dialog after the browser had refused).
  Future<LocationPermissionStatus> requestPermission() async {
    _errorMessage = null;
    _accessDenied = false;
    await _acquire();
    return _permissionStatus;
  }

  /// Fetches a fresh fix in the background. On timeout or error the last
  /// position is kept.
  Future<void> refreshCurrentPosition() async {
    if (_currentPosition == null) {
      await _acquire();
      return;
    }
    await _fetchPosition();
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
    if (!opened) _awaitingSettingsReturn = false;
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
    if (!opened) _awaitingSettingsReturn = false;
    await refreshStatus();
    return opened;
  }

  /// Resume never re-checks permission. The only exception is coming back
  /// from the settings screen we opened while we still have no position.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !_awaitingSettingsReturn) return;
    _awaitingSettingsReturn = false;
    if (_currentPosition == null) unawaited(refreshStatus());
  }

  Future<void> _acquire() {
    return _inFlight ??= _acquireOnce().whenComplete(() => _inFlight = null);
  }

  Future<void> _acquireOnce() async {
    _setLoading(true);
    try {
      _isServiceEnabled = await _safe(_locationService.isLocationServiceEnabled, true);
      await _fetchPosition();
      if (!isAccessDenied) _startPositionStream();
    } finally {
      _setLoading(false);
    }
  }

  /// One getCurrentPosition call, waiting at most [positionTimeout]. A fix
  /// that arrives after the timeout is still applied.
  Future<void> _fetchPosition() async {
    final done = Completer<void>();
    final timer = Timer(positionTimeout, () {
      if (!done.isCompleted) done.complete();
    });
    unawaited(_locationService.getCurrentPosition().then(
      (position) {
        if (position != null) _applyPosition(position);
      },
      onError: (Object error) {
        if (error is LocationPermissionDeniedException) {
          // Ignored once we have a position: never flip "off" mid-session.
          if (_currentPosition == null) {
            _accessDenied = true;
            _permissionStatus = error.permanent
                ? LocationPermissionStatus.deniedForever
                : LocationPermissionStatus.denied;
            _stopPositionStream();
            _notifySafe();
          }
        } else {
          _errorMessage = 'Unable to determine your current location.';
        }
      },
    ).whenComplete(() {
      timer.cancel();
      if (!done.isCompleted) done.complete();
    }));
    await done.future;
  }

  void _applyPosition(LocationPosition position) {
    _currentPosition = position;
    _accessDenied = false;
    _permissionStatus = LocationPermissionStatus.granted;
    _errorMessage = null;
    _notifySafe();
  }

  static Future<T> _safe<T>(Future<T> Function() call, T fallback) async {
    try {
      return await call();
    } catch (_) {
      return fallback;
    }
  }

  void _startServiceStatusListener() {
    if (_serviceSubscription != null) return;
    _serviceSubscription = _locationService.serviceStatusStream.listen(
      (enabled) {
        if (_isServiceEnabled == enabled) return;
        _isServiceEnabled = enabled;
        // GPS turned back on with no fix yet: try again. Turned off: keep
        // the last position.
        if (enabled && _currentPosition == null) unawaited(_acquire());
        _notifySafe();
      },
      onError: (_) {},
    );
  }

  void _startPositionStream() {
    if (_positionSubscription != null || _disposed) return;
    _positionSubscription = _locationService
        .getPositionStream(
          interval: const Duration(seconds: 5),
          distanceFilterMeters: 10,
        )
        .listen(
          _applyPosition,
          // Stream errors (timeouts, denied mid-session) keep the last fix.
          onError: (_) {},
        );
  }

  void _stopPositionStream() {
    unawaited(_positionSubscription?.cancel());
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
    if (identical(_instance, this)) _instance = null;
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_serviceSubscription?.cancel());
    unawaited(_positionSubscription?.cancel());
    super.dispose();
  }
}
