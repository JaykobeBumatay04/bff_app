// TEMPORARY sample data for the UI. Replace with Supabase queries later;
// screens only read from the values below.

import '../core/widgets/status_badge.dart' show SubmissionStatus;

class Place {
  const Place({
    required this.name,
    required this.type,
    required this.distance,
    required this.rating,
    required this.priceRange,
    this.imageUrl,
  });

  final String name;
  final String type;
  final String distance;
  final double rating;
  final String priceRange;
  final String? imageUrl;
}

/// Shown under the greeting when location is allowed.
const String sampleCurrentArea = 'Sampaloc, Manila';

/// An update about one of the user's submissions (KB-08).
class AppNotification {
  const AppNotification({
    required this.id,
    required this.status,
    required this.title,
    required this.message,
    required this.time,
    this.unread = false,
  });

  final String id;

  /// Picks the icon and its color.
  final SubmissionStatus status;
  final String title;
  final String message;

  /// Relative time shown on the right, e.g. '2h', '1d'.
  final String time;

  /// Unread when loaded. Reading it later is tracked in AppState.
  final bool unread;
}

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
const List<Place> sampleNearbyPlaces = [
  Place(name: "Aling Nena's Karinderya", type: 'Karinderya', distance: '350 m', rating: 4.5, priceRange: '₱20–₱89'),
  Place(name: "Kuya's Silogan", type: 'Food stall', distance: '500 m', rating: 4.8, priceRange: '₱25–₱85'),
  Place(name: 'Tapa King Express', type: 'Small restaurant', distance: '1.2 km', rating: 4.1, priceRange: '₱65–₱99'),
];

/// Home "Browse by category" tiles, in display order.
const List<String> sampleCategories = ['Rice meals', 'Ulam', 'Silog', 'Merienda', 'Drinks', 'Other'];
