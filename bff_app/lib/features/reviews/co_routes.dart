import 'package:flutter/widgets.dart';

import '../../core/routes.dart';
import 'screens/reviews_list_screen.dart';
import 'screens/write_review_screen.dart';

final Map<String, WidgetBuilder> coRoutes = {
  Routes.reviews: (_) => const ReviewsListScreen(),
  Routes.writeReview: (_) => const WriteReviewScreen(),
};