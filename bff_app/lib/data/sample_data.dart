// TEMPORARY sample data for the UI. Replace with Supabase queries later;
// screens only read from the values below.

import '../core/widgets/status_badge.dart' show SubmissionStatus;
import '../models/app_notification.dart';
import '../models/establishment.dart';

// Re-exported so existing `import 'sample_data.dart'` lines keep seeing the
// model classes.
export '../models/app_notification.dart';
export '../models/establishment.dart';

/// Shown under the greeting when location is allowed.
const String sampleCurrentArea = 'Sampaloc, Manila';

/// Notifications per user email, newest first. Anyone not listed here
/// (guests, newly registered accounts) gets none, which shows KB-09.
const Map<String, List<AppNotification>> sampleNotifications = {
  'ana@ust.edu.ph': [
    AppNotification(
      id: 'n1',
      status: SubmissionStatus.approved,
      title: 'Submission approved',
      message: "Aling Nena's Karinderya is now live",
      time: '2h',
      unread: true,
    ),
    AppNotification(
      id: 'n2',
      status: SubmissionStatus.changesRequested,
      title: 'Changes requested',
      message: "Update prices – Kuya's Silogan",
      time: '1d',
      unread: true,
    ),
    AppNotification(
      id: 'n3',
      status: SubmissionStatus.rejected,
      title: 'Submission rejected',
      message: 'New listing – Tapsi ni Vivian',
      time: '3d',
    ),
    AppNotification(
      id: 'n4',
      status: SubmissionStatus.approved,
      title: 'Price change approved',
      message: 'Tapa King Express',
      time: '5d',
    ),
  ],
};

/// Home "Nearby places" (within 2 km).
final List<Establishment> sampleNearbyPlaces = [
  Establishment(name: "Aling Nena's Karinderya", type: 'Karinderya', distance: '350 m', rating: 4.5, priceRange: '₱20–₱89'),
  Establishment(name: "Kuya's Silogan", type: 'Food stall', distance: '500 m', rating: 4.8, priceRange: '₱25–₱85'),
  Establishment(name: 'Tapa King Express', type: 'Small restaurant', distance: '1.2 km', rating: 4.1, priceRange: '₱65–₱99'),
];

/// Home "Browse by category" tiles, in display order.
const List<String> sampleCategories = ['Rice meals', 'Ulam', 'Silog', 'Merienda', 'Drinks', 'Other'];
