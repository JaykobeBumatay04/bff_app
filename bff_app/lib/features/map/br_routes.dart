import 'package:flutter/widgets.dart';

import '../../core/routes.dart';
import 'screens/directions_screen.dart';
import 'screens/map_screen.dart';

/// Bryan's routes.
final Map<String, WidgetBuilder> brRoutes = {
  Routes.map: (_) => const MapScreen(),
  Routes.directions: (_) => const DirectionsScreen(),
};
