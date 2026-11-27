import 'package:flutter/widgets.dart';

import '../../core/routes.dart';
import '../../core/widgets/placeholder_screen.dart';

/// Keith's routes. Replace each PlaceholderScreen with the real screen,
/// keeping the route name.
final Map<String, WidgetBuilder> keRoutes = {
  Routes.contribute: (_) => const PlaceholderScreen(
    ids: 'KE-01',
    name: 'Contribute',
    owner: 'Keith',
    next: [
      NextLink('Add a new establishment', Routes.newListing),
      NextLink('Update an existing one', Routes.selectEstablishment),
    ],
  ),
  Routes.selectEstablishment: (_) => const PlaceholderScreen(
    ids: 'KE-02',
    name: 'Select establishment',
    owner: 'Keith',
    next: [
      NextLink('Pick one', Routes.updateType),
    ],
  ),
  Routes.updateType: (_) => const PlaceholderScreen(
    ids: 'KE-03',
    name: 'Update',
    owner: 'Keith',
    next: [
      NextLink('Menu', Routes.updateMenu),
      NextLink('Prices', Routes.updatePrices),
      NextLink('Business info', Routes.updateInfo),
    ],
  ),
  Routes.updateMenu: (_) => const PlaceholderScreen(
    ids: 'KE-04',
    name: 'Update menu',
    owner: 'Keith',
    next: [
      NextLink('Continue', Routes.reviewSubmission),
    ],
  ),
  Routes.updatePrices: (_) => const PlaceholderScreen(
    ids: 'KE-05',
    name: 'Update prices',
    owner: 'Keith',
    next: [
      NextLink('Continue', Routes.reviewSubmission),
    ],
  ),
  Routes.updateInfo: (_) => const PlaceholderScreen(
    ids: 'KE-06',
    name: 'Update info',
    owner: 'Keith',
    next: [
      NextLink('Continue', Routes.reviewSubmission),
    ],
  ),
  Routes.newListing: (_) => const PlaceholderScreen(
    ids: 'KE-07 · KE-08',
    name: 'New establishment',
    owner: 'Keith',
    next: [
      NextLink('Continue', Routes.reviewSubmission),
    ],
  ),
  Routes.reviewSubmission: (_) => const PlaceholderScreen(
    ids: 'KE-09',
    name: 'Review',
    owner: 'Keith',
    next: [
      NextLink('Submit', Routes.submitted),
    ],
  ),
  Routes.submitted: (_) => const PlaceholderScreen(
    ids: 'KE-10',
    name: 'Submitted',
    owner: 'Keith',
    next: [
      NextLink('Track in My submissions', Routes.mySubmissions),
      NextLink('Back to Home', Routes.home),
    ],
  ),
  Routes.mySubmissions: (_) => const PlaceholderScreen(
    ids: 'KE-11',
    name: 'My submissions',
    owner: 'Keith',
    next: [
      NextLink('Open a submission', Routes.submissionDetail),
    ],
  ),
  Routes.submissionDetail: (_) => const PlaceholderScreen(
    ids: 'KE-12 · KE-13 · KE-14',
    name: 'Submission',
    owner: 'Keith',
    next: [
      NextLink('Edit and resubmit', Routes.updatePrices),
      NextLink('View establishment', Routes.establishment),
    ],
  ),
};
