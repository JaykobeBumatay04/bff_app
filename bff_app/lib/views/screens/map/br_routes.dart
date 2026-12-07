import 'package:flutter/widgets.dart';

import 'package:bff_app/core/routes.dart';
import 'package:bff_app/views/screens/map/directions_screen.dart';
import 'package:bff_app/views/screens/map/map_screen.dart';

/// Bryan's routes.
final Map<String, WidgetBuilder> brRoutes = {
  Routes.map: (_) => const MapScreen(),
  Routes.directions: (_) => const DirectionsScreen(),
};
