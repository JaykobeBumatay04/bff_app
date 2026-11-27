import 'package:flutter/widgets.dart';

import '../../core/routes.dart';
import '../../core/widgets/placeholder_screen.dart';

/// Kobe's routes. Replace each PlaceholderScreen with the real screen,
/// keeping the route name.
final Map<String, WidgetBuilder> kbRoutes = {
  Routes.splash: (_) => const PlaceholderScreen(
    ids: 'KB-00',
    name: 'Splash',
    owner: 'Kobe',
    next: [
      NextLink('Continue to Login', Routes.login),
    ],
  ),
  Routes.login: (_) => const PlaceholderScreen(
    ids: 'KB-01 · KB-02',
    name: 'Login',
    owner: 'Kobe',
    next: [
      NextLink('Log in as User → Home', Routes.home),
      NextLink('Log in as Admin → Admin dashboard', Routes.adminDashboard),
      NextLink('Register', Routes.register),
    ],
  ),
  Routes.register: (_) => const PlaceholderScreen(
    ids: 'KB-03 · KB-04',
    name: 'Create account',
    owner: 'Kobe',
    next: [
      NextLink('Back to Login', Routes.login),
    ],
  ),
  Routes.home: (_) => const PlaceholderScreen(
    ids: 'KB-05 · KB-06 · KB-07',
    name: 'Home',
    owner: 'Kobe',
    next: [
      NextLink('Search', Routes.search),
      NextLink('Category', Routes.category),
      NextLink('Nearby place', Routes.establishment),
      NextLink('Notifications', Routes.notifications),
      NextLink('Map tab', Routes.map),
      NextLink('Save tab', Routes.saved),
      NextLink('Account tab', Routes.account),
    ],
  ),
  Routes.notifications: (_) => const PlaceholderScreen(
    ids: 'KB-08 · KB-09',
    name: 'Notifications',
    owner: 'Kobe',
    next: [
      NextLink('Open a submission', Routes.submissionDetail),
    ],
  ),
  Routes.account: (_) => const PlaceholderScreen(
    ids: 'KB-10',
    name: 'Account',
    owner: 'Kobe',
    next: [
      NextLink('Contribute', Routes.contribute),
      NextLink('My submissions', Routes.mySubmissions),
      NextLink('Log out', Routes.login),
    ],
  ),
};
