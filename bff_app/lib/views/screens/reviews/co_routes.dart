import 'package:flutter/widgets.dart';

import 'package:bff_app/core/routes.dart';
import 'package:bff_app/views/screens/reviews/reviews_list_screen.dart';
import 'package:bff_app/views/screens/reviews/write_review_screen.dart';

final Map<String, WidgetBuilder> coRoutes = {
  Routes.reviews: (_) => const ReviewsListScreen(),
  Routes.writeReview: (_) => const WriteReviewScreen(),
};