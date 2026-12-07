import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bff_app/controllers/home_controller.dart';
import 'package:bff_app/core/routes.dart';
import 'package:bff_app/core/theme/app_theme.dart';
import 'package:bff_app/main.dart';
import 'package:bff_app/models/auth_user.dart';
import 'package:bff_app/services/auth_service.dart';
import 'package:bff_app/views/screens/account/account_screen.dart';
import 'package:bff_app/views/screens/account/login_screen.dart';
import 'package:bff_app/views/screens/admin/admin_screen.dart';
import 'package:bff_app/views/screens/home/home_screen.dart';

const _user = AuthUser(id: 'u-1', email: 'ana@example.com', role: UserRole.user, name: 'Ana Santos');
const _admin = AuthUser(id: 'a-1', email: 'jd@example.com', role: UserRole.admin, name: 'JD');

/// The app as main.dart wires it, but starting at [initialRoute] the way
/// Flutter web does for a deep link such as `#/home`.
Widget _app(String initialRoute) {
  return MaterialApp(
    theme: AppTheme.light,
    initialRoute: initialRoute,
    onGenerateRoute: Routes.onGenerateRoute,
    onGenerateInitialRoutes: Routes.onGenerateInitialRoutes,
  );
}

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  setUp(() {
    // "Don't allow" saved for both users: Home opens without the KB-05
    // dialog and never touches the device location.
    SharedPreferences.setMockInitialValues({
      'kb05_location_allowed:${_user.email}': false,
      'kb05_location_allowed:${_admin.email}': false,
    });
    HomeController.instance.resetForTest();
    AuthService.instance.debugCurrentUser = null;
  });

  tearDown(() => AuthService.instance.debugCurrentUser = null);

  group('Routes.resolve', () {
    final protected = Routes.all.keys.where((r) => !Routes.publicRoutes.contains(r));

    test('public routes open without a session', () {
      for (final route in Routes.publicRoutes) {
        expect(Routes.resolve(route, null), route);
      }
    });

    test('every other route needs a session', () {
      expect(protected, containsAll([Routes.home, Routes.saved, Routes.account, Routes.contribute, Routes.adminDashboard]));
      for (final route in protected) {
        expect(Routes.resolve(route, null), Routes.login, reason: route);
      }
    });

    test('admin routes need the admin role', () {
      for (final route in [Routes.adminDashboard, Routes.reviewQueue, Routes.adminReview]) {
        expect(Routes.resolve(route, _user), Routes.home, reason: route);
        expect(Routes.resolve(route, _admin), route, reason: route);
      }
      expect(Routes.resolve(Routes.saved, _user), Routes.saved);
    });

    test('unknown routes go to home or login', () {
      expect(Routes.resolve('/nope', null), Routes.login);
      expect(Routes.resolve('/nope', _user), Routes.home);
      expect(Routes.resolve('/nope', _admin), Routes.adminDashboard);
    });
  });

  for (final route in [Routes.home, Routes.account, Routes.saved, Routes.contribute, Routes.adminDashboard]) {
    testWidgets('no session + #$route → login', (tester) async {
      await tester.pumpWidget(_app(route));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.text('Guest'), findsNothing);
      expect(find.text('Not signed in'), findsNothing);
      // Replaced, not stacked: Back has nothing to return to.
      expect(tester.state<NavigatorState>(find.byType(Navigator)).canPop(), isFalse);
    });
  }

  testWidgets('session + #/home → home', (tester) async {
    AuthService.instance.debugCurrentUser = _user;
    await tester.pumpWidget(_app(Routes.home));
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Hi, Ana!'), findsOneWidget);
  });

  testWidgets('session + #/account → account with the real user', (tester) async {
    AuthService.instance.debugCurrentUser = _user;
    await tester.pumpWidget(_app(Routes.account));
    await tester.pumpAndSettle();

    expect(find.byType(AccountScreen), findsOneWidget);
    expect(find.text('Ana Santos'), findsOneWidget);
    expect(find.text('ana@example.com'), findsOneWidget);
    expect(find.text('Guest'), findsNothing);
  });

  testWidgets('non-admin + admin route → home', (tester) async {
    AuthService.instance.debugCurrentUser = _user;
    await tester.pumpWidget(_app(Routes.reviewQueue));
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(AdminScreen), findsNothing);
  });

  testWidgets('admin + admin route → admin dashboard', (tester) async {
    AuthService.instance.debugCurrentUser = _admin;
    await tester.pumpWidget(_app(Routes.adminDashboard));
    await tester.pumpAndSettle();

    expect(find.byType(AdminScreen), findsOneWidget);
  });

  testWidgets('restored session: splash goes to home, not login', (tester) async {
    AuthService.instance.debugCurrentUser = _user;
    await tester.pumpWidget(const BffApp());
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
  });

  testWidgets('logout → login, and Back never returns to protected screens', (tester) async {
    AuthService.instance.debugCurrentUser = _user;
    await tester.pumpWidget(_app(Routes.home));
    await tester.pumpAndSettle();

    // Build some history: Home → Account → Contribute → back to Account.
    await tester.tap(find.text('Account').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Contribute'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(AccountScreen), findsOneWidget);

    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log out').last); // confirm in the dialog
    await tester.pumpAndSettle();

    expect(AuthService.instance.currentUser, isNull);
    expect(find.byType(LoginScreen), findsOneWidget);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    expect(navigator.canPop(), isFalse);

    // System / browser Back.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(AccountScreen), findsNothing);
    expect(find.byType(HomeScreen), findsNothing);

    // Browser history / typed URL back to a protected screen.
    for (final route in [Routes.account, Routes.home, Routes.saved]) {
      await tester.binding.handlePushRoute(route);
      await tester.pumpAndSettle();
      expect(find.byType(AccountScreen), findsNothing, reason: route);
      expect(find.byType(HomeScreen), findsNothing, reason: route);
      expect(find.byType(LoginScreen), findsWidgets, reason: route);
    }
  });
}
