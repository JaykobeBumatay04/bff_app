import 'package:flutter/widgets.dart';

import '../../core/routes.dart';
import 'admin_screen.dart';
import 'review_queue_screen.dart';
import 'review_submission_screen.dart';


/// Jd's routes.
final Map<String, WidgetBuilder> jdRoutes = {
  Routes.adminDashboard: (_) => const AdminScreen(), // JD-00
  Routes.reviewQueue: (_) => const ReviewQueueScreen(), // JD-01-02, JD-07
  Routes.adminReview: (_) => const ReviewSubmissionScreen(), // JD-03-06
};
