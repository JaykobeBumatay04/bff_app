// TEMPORARY sample data for the UI. Replace with Supabase queries later;
// screens only read from the values below.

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

/// Whether the bell shows the unread dot.
const bool sampleHasUnreadNotifications = true;

/// Home "Nearby places" (within 2 km).
const List<Place> sampleNearbyPlaces = [
  Place(name: "Aling Nena's Karinderya", type: 'Karinderya', distance: '350 m', rating: 4.5, priceRange: '₱20–₱89'),
  Place(name: "Kuya's Silogan", type: 'Food stall', distance: '500 m', rating: 4.8, priceRange: '₱25–₱85'),
  Place(name: 'Tapa King Express', type: 'Small restaurant', distance: '1.2 km', rating: 4.1, priceRange: '₱65–₱99'),
];

/// Home "Browse by category" tiles, in display order.
const List<String> sampleCategories = ['Rice meals', 'Ulam', 'Silog', 'Merienda', 'Drinks', 'Other'];
