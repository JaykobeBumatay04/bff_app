import '../../../data/sample_data.dart';
import '../models/review.dart';

/// Error thrown when [ReviewService] fails to load or save reviews.
class ReviewServiceException implements Exception {
  const ReviewServiceException(this.message);

  final String message;

  @override
  String toString() => 'ReviewServiceException: $message';
}

/// Temporary local service for ratings & reviews.
/// Replace the methods below with Supabase queries once backend is wired.
class ReviewService {
  ReviewService();

  static final ReviewService instance = ReviewService();

  static const Map<String, String> _samplePlaceNames = {
    'p1': "Aling Nena's Karinderya",
    'p2': "Kuya's Silogan",
    'p3': 'Tapa King Express',
  };

  final Map<String, List<Review>> _reviewsByPlace = {};
  bool _seeded = false;

  void _ensureSeeded() {
    if (_seeded) return;
    _seeded = true;

    final now = DateTime.now();

    _reviewsByPlace['p1'] = [
      Review(
        id: 'r1',
        establishmentId: 'p1',
        userId: 'u1',
        authorName: 'Ana M.',
        rating: 5,
        comment: 'Sulit yung ulam for students and generous yung rice serving. Mabait din si ate.',
        photoUrl: 'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?w=600',
        createdAt: now.subtract(const Duration(hours: 3)),
      ),
      Review(
        id: 'r2',
        establishmentId: 'p1',
        userId: 'u2',
        authorName: 'Miguel R.',
        rating: 4,
        comment: 'Mabilis yung service kahit lunch rush. Medyo puno lang around 12 PM.',
        createdAt: now.subtract(const Duration(days: 2)),
      ),
    ];

    _reviewsByPlace['p2'] = [
      Review(
        id: 'r3',
        establishmentId: 'p2',
        userId: 'u3',
        authorName: 'Bea C.',
        rating: 5,
        comment: 'Crispy tapsilog and super budget-friendly after late classes.',
        createdAt: now.subtract(const Duration(days: 1)),
      ),
    ];

    // 'p3' (Tapa King Express) intentionally has no reviews to show CO-07 empty state.
  }

  /// Resolves a display name for an establishment ID.
  String resolvePlaceName(String establishmentId, {String? fallbackName}) {
    if (fallbackName != null && fallbackName.trim().isNotEmpty) {
      return fallbackName.trim();
    }

    final key = establishmentId.trim();
    if (_samplePlaceNames.containsKey(key)) {
      return _samplePlaceNames[key]!;
    }

    for (final place in sampleNearbyPlaces) {
      if (place.name.toLowerCase() == key.toLowerCase()) {
        return place.name;
      }
    }

    return sampleNearbyPlaces.isNotEmpty ? sampleNearbyPlaces.first.name : 'Establishment';
  }

  /// Fetches reviews for [establishmentId], newest first.
  Future<List<Review>> fetchReviews(String establishmentId) async {
    _ensureSeeded();
    final key = establishmentId.trim();
    if (key.isEmpty) return const [];

    final list = List<Review>.from(_reviewsByPlace[key] ?? const []);
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  /// Adds a new review locally and returns the saved [Review].
  Future<Review> submitReview({
    required String establishmentId,
    required int rating,
    required String comment,
    String? photoUrl,
    String authorName = 'You',
  }) async {
    _ensureSeeded();
    final key = establishmentId.trim();
    if (key.isEmpty) {
      throw const ReviewServiceException('Missing establishment ID.');
    }

    final cleanedPhoto = photoUrl?.trim();
    final review = Review(
      id: 'r-${DateTime.now().millisecondsSinceEpoch}',
      establishmentId: key,
      userId: 'local-user',
      authorName: authorName,
      rating: rating.clamp(1, 5),
      comment: comment.trim(),
      photoUrl: (cleanedPhoto != null && cleanedPhoto.isNotEmpty) ? cleanedPhoto : null,
      createdAt: DateTime.now(),
    );

    _reviewsByPlace.putIfAbsent(key, () => []);
    _reviewsByPlace[key]!.insert(0, review);
    return review;
  }
}