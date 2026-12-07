import 'package:flutter/material.dart';

import 'package:bff_app/core/routes.dart';

/// One page transition for every pushed screen, on every platform:
/// - most screens: fade + slight slide up (250 ms, easeOutCubic);
/// - bottom-nav tabs (Home, Map, Saved, Account) and the admin home: a quick
///   fade (~200 ms), no slide;
/// - Login (from Splash, Register or Log out): a fade.
/// Back navigation plays the same animation in reverse.
class BffPageTransitionsBuilder extends PageTransitionsBuilder {
  const BffPageTransitionsBuilder();

  static const _duration = Duration(milliseconds: 250);

  /// Routes that should only fade in.
  static const _fadeOnly = {
    Routes.home,
    Routes.map,
    Routes.saved,
    Routes.account,
    Routes.adminDashboard,
    Routes.login,
  };

  @override
  Duration get transitionDuration => _duration;

  @override
  Duration get reverseTransitionDuration => _duration;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (_fadeOnly.contains(route.settings.name)) {
      // Finishes in 200 of the 250 ms.
      return FadeTransition(
        opacity: CurvedAnimation(
          parent: animation,
          curve: const Interval(0, 0.8, curve: Curves.easeOut),
          reverseCurve: const Interval(0, 0.8, curve: Curves.easeIn),
        ),
        child: child,
      );
    }

    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero).animate(curved),
        child: child,
      ),
    );
  }
}

/// The same builder for every platform (Android, iOS, web on any OS, desktop).
final PageTransitionsTheme bffPageTransitionsTheme = PageTransitionsTheme(
  builders: {
    for (final platform in TargetPlatform.values) platform: const BffPageTransitionsBuilder(),
  },
);
