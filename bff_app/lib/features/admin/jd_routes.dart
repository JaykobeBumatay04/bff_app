import 'package:flutter/widgets.dart';

import '../../core/routes.dart';
import '../../core/widgets/placeholder_screen.dart';

/// JD's routes. Replace each PlaceholderScreen with the real screen,
/// keeping the route name.
final Map<String, WidgetBuilder> jdRoutes = {
  Routes.adminDashboard: (_) => const PlaceholderScreen(
    ids: 'JD-01',
    name: 'Admin',
    owner: 'JD',
    next: [
      NextLink('Open review queue', Routes.reviewQueue),
      NextLink('Log out', Routes.login),
    ],
  ),
  Routes.reviewQueue: (_) => const PlaceholderScreen(
    ids: 'JD-02 · JD-03 · JD-08',
    name: 'Review queue',
    owner: 'JD',
    next: [
      NextLink('Open a submission', Routes.adminReview),
    ],
  ),
  Routes.adminReview: (_) => const PlaceholderScreen(
    ids: 'JD-04 to JD-07',
    name: 'Review submission',
    owner: 'JD',
  ),
};
