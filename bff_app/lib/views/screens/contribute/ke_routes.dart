import 'package:flutter/widgets.dart';

import 'package:bff_app/core/routes.dart';
import 'package:bff_app/views/screens/contribute/contribute_flow_screens.dart';
import 'package:bff_app/views/screens/contribute/contribute_form_screens.dart';
import 'package:bff_app/views/screens/contribute/my_submissions_screens.dart';

/// Keith's routes (KE-01 through KE-14).
final Map<String, WidgetBuilder> keRoutes = {
  Routes.contribute: (_) => const ContributeScreen(), // KE-01
  Routes.selectEstablishment: (_) => const SelectEstablishmentScreen(), // KE-02
  Routes.updateType: (_) => const UpdateTypeScreen(), // KE-03
  Routes.updateMenu: (_) => const UpdateMenuScreen(), // KE-04
  Routes.updatePrices: (_) => const UpdatePricesScreen(), // KE-05
  Routes.updateInfo: (_) => const UpdateInfoScreen(), // KE-06
  Routes.newListing: (_) => const NewListingScreen(), // KE-07, KE-08
  Routes.reviewSubmission: (_) => const ReviewSubmissionDraftScreen(), // KE-09
  Routes.submitted: (_) => const SubmittedScreen(), // KE-10
  Routes.mySubmissions: (_) => const MySubmissionsScreen(), // KE-11
  Routes.submissionDetail: (_) => const SubmissionDetailScreen(), // KE-12 to KE-14
};