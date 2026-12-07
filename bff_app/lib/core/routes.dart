import 'package:flutter/material.dart';

import 'package:bff_app/models/auth_user.dart';
import 'package:bff_app/services/auth_service.dart';

import 'package:bff_app/views/screens/account/kb_routes.dart';
import 'package:bff_app/views/screens/admin/jd_routes.dart';
import 'package:bff_app/views/screens/contribute/ke_routes.dart';
import 'package:bff_app/views/screens/map/br_routes.dart';
import 'package:bff_app/views/screens/reviews/co_routes.dart';
import 'package:bff_app/views/screens/search/rj_routes.dart';
import 'package:bff_app/views/widgets/auth_gate.dart';
import 'package:bff_app/views/widgets/widget_gallery.dart';

/// Every route name in BFF. Error, empty and dialog states (e.g. KB-02,
/// RJ-06) live inside these screens, not as separate routes.
class Routes {
  Routes._();

  // KB – Kobe
  static const splash = '/splash'; // KB-00
  static const login = '/login'; // KB-01, KB-02
  static const register = '/register'; // KB-03, KB-04
  static const home = '/home'; // KB-05, KB-06, KB-07
  static const notifications = '/notifications'; // KB-08, KB-09
  static const account = '/account'; // KB-10

  // RJ – Rjon
  static const search = '/search'; // RJ-01 to RJ-04
  static const results = '/results'; // RJ-05, RJ-06, RJ-08
  static const category = '/category'; // RJ-07
  static const establishment = '/establishment'; // RJ-09, RJ-10
  static const saved = '/saved'; // RJ-11, RJ-12

  // BR – Bryan
  static const map = '/map'; // BR-01 to BR-06
  static const directions = '/directions'; // BR-07 (opens the phone's map app)

  // CO – Coleen
  static const reviews = '/reviews'; // CO-01, CO-02, CO-07
  static const writeReview = '/write-review'; // CO-03 to CO-06

  // KE – Keith
  static const contribute = '/contribute'; // KE-01
  static const selectEstablishment = '/select-establishment'; // KE-02
  static const updateType = '/update-type'; // KE-03
  static const updateMenu = '/update-menu'; // KE-04
  static const updatePrices = '/update-prices'; // KE-05
  static const updateInfo = '/update-info'; // KE-06
  static const newListing = '/new-listing'; // KE-07, KE-08
  static const reviewSubmission = '/review-submission'; // KE-09
  static const submitted = '/submitted'; // KE-10
  static const mySubmissions = '/my-submissions'; // KE-11
  static const submissionDetail = '/submission-detail'; // KE-12 to KE-14

  // JD – JD
  static const adminDashboard = '/admin'; // JD-01
  static const reviewQueue = '/admin/queue'; // JD-02, JD-03, JD-08
  static const adminReview = '/admin/review'; // JD-04 to JD-07

  // Shared – dev tool to preview every shared widget
  static const gallery = '/gallery';

  static final Map<String, WidgetBuilder> all = {
    ...kbRoutes,
    ...rjRoutes,
    ...brRoutes,
    ...coRoutes,
    ...keRoutes,
    ...jdRoutes,
    gallery: (_) => const WidgetGallery(),
  };

  // ---- Auth guard ----

  /// The only routes that open without a signed-in user.
  static const Set<String> publicRoutes = {splash, login, register};

  /// Routes that also need the admin role.
  static bool isAdminRoute(String name) => name == adminDashboard || name.startsWith('$adminDashboard/');

  /// Where a signed-in user lands (after login, or from splash).
  static String homeFor(AuthUser user) => user.role == UserRole.admin ? adminDashboard : home;

  /// The route actually shown for [name], given who is signed in:
  /// - public routes always open;
  /// - anything else with nobody signed in → [login];
  /// - admin routes for a non-admin → [home];
  /// - unknown routes → the user's home, or [login].
  static String resolve(String? name, AuthUser? user) {
    final requested = name ?? splash;
    if (publicRoutes.contains(requested)) return requested;
    if (user == null) return login;
    if (!all.containsKey(requested)) return homeFor(user);
    if (isAdminRoute(requested) && user.role != UserRole.admin) return home;
    return requested;
  }

  /// MaterialApp.onGenerateRoute. Use instead of `routes:` (which skips the
  /// guard). A redirect replaces the requested route: the protected screen is
  /// never built or added to history, so Back can't return to it.
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final target = resolve(settings.name, AuthService.instance.currentUser);
    final redirected = target != settings.name;
    final screen = all[target]!;
    return MaterialPageRoute<dynamic>(
      settings: redirected ? RouteSettings(name: target) : settings,
      builder: publicRoutes.contains(target)
          ? screen
          : (_) => AuthGate(builder: screen, loginRoute: login),
    );
  }

  /// MaterialApp.onGenerateInitialRoutes. On web the first route comes from
  /// the URL (e.g. `#/account`); open just that route, guarded, instead of
  /// Flutter's default stack of every path prefix.
  static List<Route<dynamic>> onGenerateInitialRoutes(String initialRoute) {
    final name = initialRoute.isEmpty || initialRoute == Navigator.defaultRouteName ? splash : initialRoute;
    return [onGenerateRoute(RouteSettings(name: name))];
  }
}
