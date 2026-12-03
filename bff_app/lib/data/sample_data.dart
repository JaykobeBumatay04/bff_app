// TEMPORARY sample data for the UI. Replace with Supabase queries later;
// screens only read from the values below.

import '../core/widgets/status_badge.dart' show SubmissionStatus;
import '../features/search/search_models.dart';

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

/// Establishment types used in Smart Filters.
const List<String> sampleEstablishmentTypes = ['Karinderya', 'Food stall', 'Small restaurant'];

/// Full establishment details for RJ-09 / RJ-10 and Saved Places.
const List<EstablishmentDetail> sampleEstablishments = [
  EstablishmentDetail(
    id: 'est_aling_nena',
    name: "Aling Nena's Karinderya",
    type: 'Karinderya',
    address: 'P. Noval St., Sampaloc, Manila',
    hours: '6:00 AM – 8:00 PM',
    contact: '0917 123 4567',
    distanceMeters: 350,
    distanceLabel: '350 m',
    rating: 4.5,
    reviewCount: 24,
    priceRange: '₱20–₱89',
  ),
  EstablishmentDetail(
    id: 'est_kuyas_silogan',
    name: "Kuya's Silogan",
    type: 'Food stall',
    address: 'Dapitan St., Sampaloc, Manila',
    hours: '7:00 AM – 10:00 PM',
    contact: '0918 234 5678',
    distanceMeters: 500,
    distanceLabel: '500 m',
    rating: 4.8,
    reviewCount: 38,
    priceRange: '₱25–₱85',
  ),
  EstablishmentDetail(
    id: 'est_tapa_king',
    name: 'Tapa King Express',
    type: 'Small restaurant',
    address: 'España Blvd., Sampaloc, Manila',
    hours: '8:00 AM – 9:00 PM',
    contact: '0919 345 6789',
    distanceMeters: 1200,
    distanceLabel: '1.2 km',
    rating: 4.1,
    reviewCount: 15,
    priceRange: '₱65–₱99',
  ),
];

/// Sample meals for Search, Results, Category Results, Menus, and Saved Meals.
const List<Meal> sampleMeals = [
  // Aling Nena's Karinderya (350 m)
  Meal(
    id: 'meal_1',
    placeId: 'est_aling_nena',
    placeName: "Aling Nena's Karinderya",
    placeType: 'Karinderya',
    name: 'Longsilog',
    category: 'Silog',
    price: 75,
    distanceMeters: 350,
    distanceLabel: '350 m',
    rating: 4.5,
  ),
  Meal(
    id: 'meal_2',
    placeId: 'est_aling_nena',
    placeName: "Aling Nena's Karinderya",
    placeType: 'Karinderya',
    name: 'Pork Adobo with Rice',
    category: 'Rice meals',
    price: 65,
    distanceMeters: 350,
    distanceLabel: '350 m',
    rating: 4.5,
  ),
  Meal(
    id: 'meal_3',
    placeId: 'est_aling_nena',
    placeName: "Aling Nena's Karinderya",
    placeType: 'Karinderya',
    name: 'Sinigang na Baboy',
    category: 'Ulam',
    price: 55,
    distanceMeters: 350,
    distanceLabel: '350 m',
    rating: 4.5,
  ),
  Meal(
    id: 'meal_4',
    placeId: 'est_aling_nena',
    placeName: "Aling Nena's Karinderya",
    placeType: 'Karinderya',
    name: 'Ginisang Monggo',
    category: 'Ulam',
    price: 35,
    distanceMeters: 350,
    distanceLabel: '350 m',
    rating: 4.5,
  ),
  Meal(
    id: 'meal_5',
    placeId: 'est_aling_nena',
    placeName: "Aling Nena's Karinderya",
    placeType: 'Karinderya',
    name: 'Turon (2 pcs)',
    category: 'Merienda',
    price: 20,
    distanceMeters: 350,
    distanceLabel: '350 m',
    rating: 4.5,
  ),
  Meal(
    id: 'meal_6',
    placeId: 'est_aling_nena',
    placeName: "Aling Nena's Karinderya",
    placeType: 'Karinderya',
    name: 'Iced Tea',
    category: 'Drinks',
    price: 20,
    distanceMeters: 350,
    distanceLabel: '350 m',
    rating: 4.5,
  ),
  Meal(
    id: 'meal_7',
    placeId: 'est_aling_nena',
    placeName: "Aling Nena's Karinderya",
    placeType: 'Karinderya',
    name: 'Extra Rice',
    category: 'Other',
    price: 15,
    distanceMeters: 350,
    distanceLabel: '350 m',
    rating: 4.5,
  ),

  // Kuya's Silogan (500 m)
  Meal(
    id: 'meal_8',
    placeId: 'est_kuyas_silogan',
    placeName: "Kuya's Silogan",
    placeType: 'Food stall',
    name: 'Tapsilog',
    category: 'Silog',
    price: 85,
    distanceMeters: 500,
    distanceLabel: '500 m',
    rating: 4.8,
  ),
  Meal(
    id: 'meal_9',
    placeId: 'est_kuyas_silogan',
    placeName: "Kuya's Silogan",
    placeType: 'Food stall',
    name: 'Hotsilog',
    category: 'Silog',
    price: 70,
    distanceMeters: 500,
    distanceLabel: '500 m',
    rating: 4.8,
  ),
  Meal(
    id: 'meal_10',
    placeId: 'est_kuyas_silogan',
    placeName: "Kuya's Silogan",
    placeType: 'Food stall',
    name: 'Tocilog',
    category: 'Silog',
    price: 75,
    distanceMeters: 500,
    distanceLabel: '500 m',
    rating: 4.8,
  ),
  Meal(
    id: 'meal_11',
    placeId: 'est_kuyas_silogan',
    placeName: "Kuya's Silogan",
    placeType: 'Food stall',
    name: 'Lomi',
    category: 'Merienda',
    price: 55,
    distanceMeters: 500,
    distanceLabel: '500 m',
    rating: 4.8,
  ),
  Meal(
    id: 'meal_12',
    placeId: 'est_kuyas_silogan',
    placeName: "Kuya's Silogan",
    placeType: 'Food stall',
    name: 'Calamansi Juice',
    category: 'Drinks',
    price: 25,
    distanceMeters: 500,
    distanceLabel: '500 m',
    rating: 4.8,
  ),

  // Tapa King Express (1.2 km)
  Meal(
    id: 'meal_13',
    placeId: 'est_tapa_king',
    placeName: 'Tapa King Express',
    placeType: 'Small restaurant',
    name: 'Cornsilog',
    category: 'Silog',
    price: 90,
    distanceMeters: 1200,
    distanceLabel: '1.2 km',
    rating: 4.1,
  ),
  Meal(
    id: 'meal_14',
    placeId: 'est_tapa_king',
    placeName: 'Tapa King Express',
    placeType: 'Small restaurant',
    name: 'Tapa Rice Bowl',
    category: 'Rice meals',
    price: 99,
    distanceMeters: 1200,
    distanceLabel: '1.2 km',
    rating: 4.1,
  ),
  Meal(
    id: 'meal_15',
    placeId: 'est_tapa_king',
    placeName: 'Tapa King Express',
    placeType: 'Small restaurant',
    name: 'Chicken Inasal Rice',
    category: 'Rice meals',
    price: 95,
    distanceMeters: 1200,
    distanceLabel: '1.2 km',
    rating: 4.1,
  ),
  Meal(
    id: 'meal_16',
    placeId: 'est_tapa_king',
    placeName: 'Tapa King Express',
    placeType: 'Small restaurant',
    name: 'Beef Caldereta',
    category: 'Ulam',
    price: 85,
    distanceMeters: 1200,
    distanceLabel: '1.2 km',
    rating: 4.1,
  ),
  Meal(
    id: 'meal_17',
    placeId: 'est_tapa_king',
    placeName: 'Tapa King Express',
    placeType: 'Small restaurant',
    name: "Sago't Gulaman",
    category: 'Drinks',
    price: 35,
    distanceMeters: 1200,
    distanceLabel: '1.2 km',
    rating: 4.1,
  ),
];