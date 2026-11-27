import 'package:flutter/widgets.dart';

import '../../core/routes.dart';
import 'account_screen.dart';
import 'home_screen.dart';
import 'login_screen.dart';
import 'notifications_screen.dart';
import 'register_screen.dart';
import 'splash_screen.dart';

/// Kobe's routes.
final Map<String, WidgetBuilder> kbRoutes = {
  Routes.splash: (_) => const SplashScreen(), // KB-00
  Routes.login: (_) => const LoginScreen(), // KB-01, KB-02
  Routes.register: (_) => const RegisterScreen(), // KB-03, KB-04
  Routes.home: (_) => const HomeScreen(), // KB-05, KB-06, KB-07
  Routes.notifications: (_) => const NotificationsScreen(), // KB-08, KB-09
  Routes.account: (_) => const AccountScreen(), // KB-10
};
