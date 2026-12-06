import 'package:flutter/widgets.dart';

import '../../core/routes.dart';
import 'category_screen.dart';
import 'establishment_screen.dart';
import 'results_screen.dart';
import 'saved_screen.dart';
import 'search_screen.dart';

/// Rjon's routes (RJ-01 to RJ-12).
final Map<String, WidgetBuilder> rjRoutes = {
  Routes.search: (_) => const SearchScreen(),
  Routes.results: (_) => const ResultsScreen(),
  Routes.category: (_) => const CategoryScreen(),
  Routes.establishment: (_) => const EstablishmentScreen(),
  Routes.saved: (_) => const SavedScreen(),
};