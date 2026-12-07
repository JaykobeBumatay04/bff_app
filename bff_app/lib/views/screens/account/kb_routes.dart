import 'package:flutter/widgets.dart';

import 'package:bff_app/core/routes.dart';
import 'package:bff_app/views/screens/account/account_screen.dart';
import 'package:bff_app/views/screens/home/home_screen.dart';
import 'package:bff_app/views/screens/account/login_screen.dart';
import 'package:bff_app/views/screens/notifications/notifications_screen.dart';
import 'package:bff_app/views/screens/account/register_screen.dart';
import 'package:bff_app/views/screens/account/splash_screen.dart';

/// Kobe's routes.
final Map<String, WidgetBuilder> kbRoutes = {
  Routes.splash: (_) => const SplashScreen(), // KB-00
  Routes.login: (_) => const LoginScreen(), // KB-01, KB-02
  Routes.register: (_) => const RegisterScreen(), // KB-03, KB-04
  Routes.home: (_) => const HomeScreen(), // KB-05, KB-06, KB-07
  Routes.notifications: (_) => const NotificationsScreen(), // KB-08, KB-09
  Routes.account: (_) => const AccountScreen(), // KB-10
};
