import 'package:flutter/widgets.dart';

import 'package:bff_app/core/routes.dart';
import 'package:bff_app/views/screens/search/category_screen.dart';
import 'package:bff_app/views/screens/search/establishment_screen.dart';
import 'package:bff_app/views/screens/search/results_screen.dart';
import 'package:bff_app/views/screens/saved/saved_screen.dart';
import 'package:bff_app/views/screens/search/search_screen.dart';

/// Rjon's routes (RJ-01 to RJ-12).
final Map<String, WidgetBuilder> rjRoutes = {
  Routes.search: (_) => const SearchScreen(),
  Routes.results: (_) => const ResultsScreen(),
  Routes.category: (_) => const CategoryScreen(),
  Routes.establishment: (_) => const EstablishmentScreen(),
  Routes.saved: (_) => const SavedScreen(),
};