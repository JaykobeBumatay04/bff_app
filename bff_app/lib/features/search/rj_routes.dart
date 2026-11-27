import 'package:flutter/widgets.dart';

import '../../core/routes.dart';
import '../../core/widgets/placeholder_screen.dart';

/// Rjon's routes. Replace each PlaceholderScreen with the real screen,
/// keeping the route name.
final Map<String, WidgetBuilder> rjRoutes = {
  Routes.search: (_) => const PlaceholderScreen(
    ids: 'RJ-01 · RJ-02 · RJ-03 · RJ-04',
    name: 'Search',
    owner: 'Rjon',
    next: [
      NextLink('Search', Routes.results),
    ],
  ),
  Routes.results: (_) => const PlaceholderScreen(
    ids: 'RJ-05 · RJ-06 · RJ-08',
    name: 'Results',
    owner: 'Rjon',
    next: [
      NextLink('Open a meal', Routes.establishment),
    ],
  ),
  Routes.category: (_) => const PlaceholderScreen(
    ids: 'RJ-07',
    name: 'Category results',
    owner: 'Rjon',
    next: [
      NextLink('Open a meal', Routes.establishment),
    ],
  ),
  Routes.establishment: (_) => const PlaceholderScreen(
    ids: 'RJ-09 · RJ-10',
    name: 'Establishment details',
    owner: 'Rjon',
    next: [
      NextLink('Directions', Routes.directions),
      NextLink('Ratings & reviews', Routes.reviews),
      NextLink('Suggest an update', Routes.updateType),
    ],
  ),
  Routes.saved: (_) => const PlaceholderScreen(
    ids: 'RJ-11 · RJ-12',
    name: 'Saved',
    owner: 'Rjon',
    next: [
      NextLink('Open a saved meal', Routes.establishment),
    ],
  ),
};
