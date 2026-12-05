import 'package:flutter/foundation.dart';

import '../../../data/place.dart';
import '../models/review.dart';
import '../services/review_service.dart';

class ReviewController extends ChangeNotifier {
  ReviewController({ReviewService? reviewService})
      : _reviewService = reviewService ?? ReviewService.instance;

  final ReviewService _reviewService;

  String _placeId = 'p1';
  String _placeName = 'Establishment';
  List<Review> _reviews = const [];
  bool _isLoading = false;
  bool _isSubmitting = false;
  bool _hasLoaded = false;
  String? _errorMessage;
  bool _disposed = false;

  String get placeId => _placeId;
  String get placeName => _placeName;
  List<Review> get reviews => List.unmodifiable(_reviews);
  int get reviewCount => _reviews.length;

  double get averageRating {
    if (_reviews.isEmpty) return 0;
    final sum = _reviews.fold<int>(0, (total, item) => total + item.rating);
    return sum / _reviews.length;
  }

  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  bool get hasLoaded => _hasLoaded;
  String? get errorMessage => _errorMessage;

  /// True when loaded cleanly with zero reviews (CO-07).
  bool get isEmptyReviews =>
      !_isLoading && _hasLoaded && _errorMessage == null && _reviews.isEmpty;

  /// Accepts either a place ID String (team rule) or a place object as fallback.
  Future<void> loadFromRouteArgument(Object? arg) async {
    String id = 'p1';
    String? name;

    if (arg is String && arg.trim().isNotEmpty) {
      id = arg.trim();
    } else if (arg is Place) {
      id = arg.name;
      name = arg.name;
    } else if (arg != null) {
      // Fallback if another screen passes an EstablishmentDetail object.
      try {
        final dynamic obj = arg;
        final dynamic rawId = obj.id;
        final dynamic rawName = obj.name;
        if (rawId is String && rawId.trim().isNotEmpty) id = rawId.trim();
        if (rawName is String && rawName.trim().isNotEmpty) name = rawName.trim();
      } catch (_) {}
    }

    await loadReviews(id, fallbackName: name);
  }

  /// Loads reviews for [establishmentId].
  Future<void> loadReviews(String establishmentId, {String? fallbackName}) async {
    _placeId = establishmentId.trim().isEmpty ? 'p1' : establishmentId.trim();
    _placeName = _reviewService.resolvePlaceName(_placeId, fallbackName: fallbackName);
    _isLoading = true;
    _errorMessage = null;
    _notifySafe();

    try {
      _reviews = await _reviewService.fetchReviews(_placeId);
      _hasLoaded = true;
    } on ReviewServiceException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Failed to load reviews.';
    } finally {
      _isLoading = false;
      _notifySafe();
    }
  }

  /// Validates and submits a review. Returns true if saved.
  Future<bool> submitReview({
    required int rating,
    required String comment,
    String? photoUrl,
  }) async {
    if (rating < 1 || rating > 5) {
      _errorMessage = 'Please select a star rating.';
      _notifySafe();
      return false;
    }

    if (comment.trim().isEmpty) {
      _errorMessage = 'Please write a short review before submitting.';
      _notifySafe();
      return false;
    }

    _isSubmitting = true;
    _errorMessage = null;
    _notifySafe();

    try {
      final created = await _reviewService.submitReview(
        establishmentId: _placeId,
        rating: rating,
        comment: comment,
        photoUrl: photoUrl,
      );
      _reviews = [created, ..._reviews];
      _hasLoaded = true;
      return true;
    } on ReviewServiceException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Could not submit your review. Please try again.';
      return false;
    } finally {
      _isSubmitting = false;
      _notifySafe();
    }
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    _notifySafe();
  }

  void _notifySafe() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}