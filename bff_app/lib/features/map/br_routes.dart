import 'package:flutter/widgets.dart';

import '../../core/routes.dart';
import '../../core/widgets/placeholder_screen.dart';

/// Bryan's routes. Replace each PlaceholderScreen with the real screen,
/// keeping the route name.
final Map<String, WidgetBuilder> brRoutes = {
  Routes.map: (_) => const PlaceholderScreen(
    ids: 'BR-01 to BR-06',
    name: 'Map',
    owner: 'Bryan',
    next: [
      NextLink('View details', Routes.establishment),
      NextLink('Directions', Routes.directions),
    ],
  ),
  Routes.directions: (_) => const PlaceholderScreen(
    ids: 'BR-07',
    name: 'Directions',
    owner: 'Bryan',
  ),
};
