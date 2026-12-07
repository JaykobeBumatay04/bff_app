import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bff_app/controllers/app_state.dart';
import 'package:bff_app/controllers/home_controller.dart';
import 'package:bff_app/controllers/location_controller.dart';
import 'package:bff_app/controllers/nearby_places_controller.dart';
import 'package:bff_app/core/routes.dart';
import 'package:bff_app/core/theme/app_theme.dart';
import 'package:bff_app/models/auth_user.dart';
import 'package:bff_app/services/auth_service.dart';
import 'package:bff_app/services/location_service.dart';
import 'package:bff_app/views/screens/home/home_screen.dart';
import 'package:bff_app/views/widgets/widgets.dart';

/// Near UST, where the sample establishments are.
const _ust = LocationPosition(latitude: 14.6091, longitude: 120.9896);
const _moved = LocationPosition(latitude: 14.6095, longitude: 120.9900);

const _ana = AuthUser(id: 'u-ana', email: 'ana@example.com', role: UserRole.user, name: 'Ana Santos');
const _ben = AuthUser(id: 'u-ben', email: 'ben@example.com', role: UserRole.user, name: 'Ben Cruz');

/// Scriptable location backend. [onGet] decides what each
/// getCurrentPosition call does (value, delay, throw).
class FakeLocationProvider implements LocationProvider {
  FakeLocationProvider({this.permission = LocationPermissionStatus.granted});

  /// What the (unreliable on web) permission check reports.
  LocationPermissionStatus permission;
  Future<LocationPosition?> Function() onGet = () async => _ust;

  int checkCalls = 0;
  int requestCalls = 0;
  int getCalls = 0;

  final StreamController<LocationPosition> positions = StreamController<LocationPosition>.broadcast();

  @override
  Future<LocationPermissionStatus> checkPermission() async {
    checkCalls++;
    return permission;
  }

  @override
  Future<LocationPermissionStatus> requestPermission() async {
    requestCalls++;
    return permission;
  }

  @override
  Future<bool> isLocationServiceEnabled() async => true;

  @override
  Stream<bool> get serviceStatusStream => const Stream<bool>.empty();

  @override
  Future<LocationPosition?> getCurrentPosition() {
    getCalls++;
    return onGet();
  }

  @override
  Stream<LocationPosition> getPositionStream({
    Duration interval = const Duration(seconds: 5),
    double distanceFilterMeters = 10,
  }) =>
      positions.stream;
}

String _prefsKey(String email) => 'kb05_location_allowed:$email';

late FakeLocationProvider fake;
late LocationController location;

LocationController _makeController({Duration timeout = const Duration(seconds: 2)}) {
  return LocationController(
    locationService: LocationService(provider: fake, appState: AppState.instance),
    positionTimeout: timeout,
  );
}

Widget _app({String initialRoute = Routes.home}) {
  return MaterialApp(
    theme: AppTheme.light,
    initialRoute: initialRoute,
    onGenerateRoute: Routes.onGenerateRoute,
    onGenerateInitialRoutes: Routes.onGenerateInitialRoutes,
  );
}

/// Pumps a few frames; used while the KB-05 dialog is open, since the
/// skeleton shimmer behind it never settles.
Future<void> _pumpDialog(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

Finder _navTab(String label) =>
    find.descendant(of: find.byType(BffBottomNav), matching: find.text(label));

void _expectNearbyShown() {
  expect(find.text('Nearby places'), findsOneWidget);
  expect(find.byType(PlaceCard), findsWidgets);
  expect(find.text('Location off'), findsNothing);
  expect(find.text('Location is off'), findsNothing);
}

void _expectLocationOff() {
  expect(find.text('Location off'), findsOneWidget);
  expect(find.text('Location is off'), findsOneWidget);
  expect(find.text('Browse by category'), findsOneWidget);
  expect(find.text('Rice meals'), findsOneWidget);
  expect(find.text('Nearby places'), findsNothing);
}

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    HomeController.instance.resetForTest();
    NearbyPlacesController.resetSessionCache();
    AuthService.instance.debugCurrentUser = _ana;
    fake = FakeLocationProvider();
  });

  tearDown(() {
    AuthService.instance.debugCurrentUser = null;
  });

  /// Creates the session controller inside the test zone (it registers a
  /// WidgetsBinding observer).
  void useController(WidgetTester tester, {Duration timeout = const Duration(seconds: 2)}) {
    location = _makeController(timeout: timeout);
    LocationController.debugInstance = location;
    addTearDown(() {
      location.dispose();
      LocationController.debugInstance = null;
    });
  }

  testWidgets('permission granted → position → nearby shown', (tester) async {
    useController(tester);
    await tester.pumpWidget(_app());
    await _pumpDialog(tester);

    // KB-05 dialog first; the browser is only asked after "Allow".
    expect(find.text('Allow'), findsOneWidget);
    expect(fake.getCalls, 0);
    await tester.tap(find.text('Allow'));
    await tester.pumpAndSettle();

    expect(location.currentPosition, _ust);
    _expectNearbyShown();
  });

  for (final reported in [LocationPermissionStatus.unknown, LocationPermissionStatus.denied]) {
    testWidgets('Safari: checkPermission says ${reported.name} but getCurrentPosition works → nearby, not "Location off"',
        (tester) async {
      fake.permission = reported;
      SharedPreferences.setMockInitialValues({_prefsKey(_ana.email): true});
      useController(tester);

      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();

      _expectNearbyShown();
      expect(location.currentPosition, _ust);
      // The unreliable check never overwrote the user's answer.
      expect(HomeController.instance.locationAllowed(_ana.email), isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(_prefsKey(_ana.email)), isTrue);

      // Even if something asks the service directly, the answer stays.
      await LocationService(provider: fake, appState: AppState.instance).checkPermission();
      await LocationService(provider: fake, appState: AppState.instance).requestPermission();
      expect(HomeController.instance.locationAllowed(_ana.email), isTrue);
    });
  }

  testWidgets('leave Home and come back 5 times → still nearby, no new prompt or fetch', (tester) async {
    SharedPreferences.setMockInitialValues({_prefsKey(_ana.email): true});
    useController(tester);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    _expectNearbyShown();
    expect(fake.getCalls, 1);
    final firstList = find.byType(PlaceCard).evaluate().length;

    for (var i = 0; i < 5; i++) {
      // Another tab...
      await tester.tap(_navTab('Account'));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsNothing);
      // ...a pushed screen and back...
      await tester.tap(_navTab('Home'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.notifications_none_outlined));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      _expectNearbyShown();
      expect(find.byType(PlaceCard).evaluate().length, firstList);
      expect(find.text('Allow'), findsNothing);
    }

    // The session position was reused: no new permission check, request or fix.
    expect(fake.getCalls, 1);
    expect(fake.checkCalls, 0);
    expect(fake.requestCalls, 0);
  });

  testWidgets("'resumed' lifecycle event → state stays on, nothing re-checked", (tester) async {
    SharedPreferences.setMockInitialValues({_prefsKey(_ana.email): true});
    useController(tester);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    _expectNearbyShown();

    // Simulate the browser reporting "denied" now (Safari), then resume.
    fake.permission = LocationPermissionStatus.denied;
    fake.onGet = () async => throw const LocationPermissionDeniedException();
    for (final state in [AppLifecycleState.inactive, AppLifecycleState.paused, AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    location.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    _expectNearbyShown();
    expect(location.currentPosition, _ust);
    expect(fake.getCalls, 1);
    expect(fake.checkCalls, 0);
  });

  testWidgets('refresh times out after a position was found → keeps last position and list', (tester) async {
    SharedPreferences.setMockInitialValues({_prefsKey(_ana.email): true});
    useController(tester);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    final before = find.byType(PlaceCard).evaluate().length;

    fake.onGet = () async => throw TimeoutException('GPS timeout');
    await location.refreshCurrentPosition();
    await tester.pumpAndSettle();

    expect(location.currentPosition, _ust);
    expect(location.isAccessDenied, isFalse);
    _expectNearbyShown();
    expect(find.byType(PlaceCard).evaluate().length, before);

    // A refresh that finds the browser refusing mid-session also keeps it.
    fake.onGet = () async => throw const LocationPermissionDeniedException();
    await location.refreshCurrentPosition();
    await tester.pumpAndSettle();
    expect(location.currentPosition, _ust);
    _expectNearbyShown();
  });

  testWidgets('slow GPS (fix takes longer than the timeout) after a position → keeps last, uses late fix',
      (tester) async {
    SharedPreferences.setMockInitialValues({_prefsKey(_ana.email): true});
    useController(tester);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    final before = find.byType(PlaceCard).evaluate().length;

    final slow = Completer<LocationPosition?>();
    fake.onGet = () => slow.future;
    var refreshDone = false;
    unawaited(location.refreshCurrentPosition().then((_) => refreshDone = true));

    await tester.pump(location.positionTimeout + const Duration(milliseconds: 10));
    expect(refreshDone, isTrue, reason: 'refresh stops waiting at the timeout');
    expect(location.currentPosition, _ust);
    _expectNearbyShown();
    expect(find.byType(PlaceCard).evaluate().length, before);

    // The fix finally arrives: used, still on.
    slow.complete(_moved);
    await tester.pumpAndSettle();
    expect(location.currentPosition, _moved);
    _expectNearbyShown();
  });

  testWidgets('getCurrentPosition throws permission denied with no prior position → "Location off"',
      (tester) async {
    SharedPreferences.setMockInitialValues({_prefsKey(_ana.email): true});
    fake.onGet = () async => throw const LocationPermissionDeniedException();
    useController(tester);

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(location.isAccessDenied, isTrue);
    _expectLocationOff();
    // The user's own answer is untouched (it was the browser that refused).
    expect(HomeController.instance.locationAllowed(_ana.email), isTrue);

    // Allowing again in our dialog asks the browser again; now it works.
    fake.onGet = () async => _ust;
    await tester.tap(find.text('Location is off'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Allow'));
    await tester.pumpAndSettle();
    _expectNearbyShown();
  });

  testWidgets('user chooses "No" in our dialog → "Location off", categories shown', (tester) async {
    useController(tester);
    await tester.pumpWidget(_app());
    await _pumpDialog(tester);

    await tester.tap(find.text('Don’t allow'));
    await tester.pumpAndSettle();

    _expectLocationOff();
    expect(fake.getCalls, 0, reason: 'the browser is never asked after "No"');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(_prefsKey(_ana.email)), isFalse);
  });

  testWidgets('first-ever load timeout with no position → fallback list, location stays on', (tester) async {
    SharedPreferences.setMockInitialValues({_prefsKey(_ana.email): true});
    final never = Completer<LocationPosition?>();
    fake.onGet = () => never.future;
    // Default controller timeout (longer than Home's 5 s), as in the app.
    useController(tester, timeout: LocationController.defaultPositionTimeout);

    await tester.pumpWidget(_app());
    await tester.pump();
    expect(find.byType(SkeletonList), findsOneWidget);

    await tester.pump(NearbyPlacesController.locationTimeout);
    await tester.pump(const Duration(milliseconds: 500));

    // As before: distances from the fallback point, not "Location off".
    expect(location.currentPosition, isNull);
    _expectNearbyShown();

    // Let the controller's own timeout run out; still on.
    await tester.pump(LocationController.defaultPositionTimeout);
    await tester.pumpAndSettle();
    _expectNearbyShown();
    never.complete(null);
    await tester.pumpAndSettle();
  });

  testWidgets('saved location answer restores correctly after logout/login', (tester) async {
    useController(tester);
    await tester.pumpWidget(_app());
    await _pumpDialog(tester);

    // Ana allows.
    await tester.tap(find.text('Allow'));
    await tester.pumpAndSettle();
    _expectNearbyShown();

    Future<void> logOut() async {
      await tester.tap(_navTab('Account'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Log out').last);
      await tester.pumpAndSettle();
      expect(find.text('Log in'), findsOneWidget);
    }

    Future<void> logIn(AuthUser user) async {
      AuthService.instance.debugCurrentUser = user;
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      unawaited(navigator.pushNamedAndRemoveUntil(Routes.home, (_) => false));
      await _pumpDialog(tester);
      await tester.pump(const Duration(milliseconds: 500));
    }

    await logOut();

    // Ben has never answered: asked, says no.
    await logIn(_ben);
    expect(find.text('Allow'), findsOneWidget);
    await tester.tap(find.text('Don’t allow'));
    await tester.pumpAndSettle();
    _expectLocationOff();
    await logOut();

    // Ana again: her "yes" is back, no prompt.
    await logIn(_ana);
    expect(find.text('Allow'), findsNothing);
    _expectNearbyShown();
    await logOut();

    // After an app restart the answers come back from storage.
    HomeController.instance.resetForTest();
    await logIn(_ben);
    expect(find.text('Allow'), findsNothing);
    _expectLocationOff();
    await logOut();

    HomeController.instance.resetForTest();
    await logIn(_ana);
    expect(find.text('Allow'), findsNothing);
    _expectNearbyShown();
  });
}
