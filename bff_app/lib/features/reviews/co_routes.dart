import 'package:flutter/widgets.dart';

import '../../core/routes.dart';
import '../../core/widgets/placeholder_screen.dart';

/// Coleen's routes. Replace each PlaceholderScreen with the real screen,
/// keeping the route name.
final Map<String, WidgetBuilder> coRoutes = {
  Routes.reviews: (_) => const PlaceholderScreen(
    ids: 'CO-01 · CO-02 · CO-07',
    name: 'Ratings & reviews',
    owner: 'Coleen',
    next: [
      NextLink('Write a review', Routes.writeReview),
    ],
  ),
  Routes.writeReview: (_) => const PlaceholderScreen(
    ids: 'CO-03 to CO-06',
    name: 'Write a review',
    owner: 'Coleen',
  ),
};
