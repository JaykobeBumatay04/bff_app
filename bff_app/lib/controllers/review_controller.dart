import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import 'package:bff_app/controllers/app_state.dart';
import 'package:bff_app/models/place.dart';
import 'package:bff_app/models/review.dart';
import 'package:bff_app/services/review_service.dart';

/// Holds review list state, selected photo, and form submission logic
class ReviewController extends ChangeNotifier {
  ReviewController({ReviewService? reviewService})
      : _reviewService = reviewService ?? ReviewService.instance;

  final ReviewService _reviewService;

  /// The signed-in user's auth id, or '' when there is none.
  static String get currentAuthUserId => ReviewService.currentAuthUserId;

  String _placeId = '';
  String _placeName = 'Establishment';
  List<Review> _reviews = const [];
  XFile? _selectedPhoto;
  Uint8List? _selectedPhotoBytes;
  bool _isLoading = false;
  bool _isSubmitting = false;
  bool _hasLoaded = false;
  String? _errorMessage;
  String? _ratingError;
  String? _commentError;
  bool _disposed = false;

  String get placeId => _placeId;
  String get placeName => _placeName;
  List<Review> get reviews => List.unmodifiable(_reviews);
  int get reviewCount => _reviews.length;

  XFile? get selectedPhoto => _selectedPhoto;
  Uint8List? get selectedPhotoBytes => _selectedPhotoBytes;
  bool get hasSelectedPhoto => _selectedPhoto != null && _selectedPhotoBytes != null;

  double get averageRating {
    if (_reviews.isEmpty) return 0;
    final sum = _reviews.fold<int>(0, (total, item) => total + item.rating);
    return sum / _reviews.length;
  }

  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  bool get hasLoaded => _hasLoaded;
  String? get errorMessage => _errorMessage;

  /// Field validation messages for the review form (CO-06).
  String? get ratingError => _ratingError;
  String? get commentError => _commentError;

  /// True when loaded cleanly with zero reviews (CO-02)
  bool get isEmptyReviews =>
      !_isLoading && _hasLoaded && _errorMessage == null && _reviews.isEmpty;

  /// Stores the photo picked by the UI screen inside the controller
  Future<void> setSelectedPhoto(XFile? file) async {
    if (file == null) return;
    final bytes = await file.readAsBytes();
    _selectedPhoto = file;
    _selectedPhotoBytes = bytes;
    _notifySafe();
  }

  void clearSelectedPhoto() {
    if (_selectedPhoto == null && _selectedPhotoBytes == null) return;
    _selectedPhoto = null;
    _selectedPhotoBytes = null;
    _notifySafe();
  }

  /// Accepts either a place ID String or a place object as fallback.
  Future<void> loadFromRouteArgument(Object? arg) async {
    String id = '';
    String? name;

    if (arg is String && arg.trim().isNotEmpty) {
      id = arg.trim();
    } else if (arg is Place) {
      id = arg.name;
      name = arg.name;
    } else if (arg != null) {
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

  /// Loads the establishment's real name and reviews from Supabase.
  Future<void> loadReviews(String establishmentId, {String? fallbackName}) async {
    _placeId = establishmentId.trim();
    if (fallbackName != null && fallbackName.trim().isNotEmpty) {
      _placeName = fallbackName.trim();
    }
    _isLoading = true;
    _errorMessage = null;
    _notifySafe();

    try {
      final resolvedName = await _reviewService.fetchPlaceName(
        _placeId,
        fallbackName: fallbackName,
      );
      _placeName = resolvedName;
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

  /// Validates and saves a new review to Supabase.
  Future<bool> submitReview({
    required int rating,
    required String comment,
  }) async {
    _ratingError = (rating < 1 || rating > 5) ? 'Please add a star rating' : null;
    _commentError = comment.trim().isEmpty ? 'Please write a review' : null;
    if (_ratingError != null || _commentError != null) {
      _errorMessage = null;
      _notifySafe();
      return false;
    }

    final currentUser = AppState.instance.currentUser;
    final rawName = currentUser?.name.trim() ?? '';
    final fallbackName = rawName.isNotEmpty ? rawName : 'Thomasian';

    _isSubmitting = true;
    _errorMessage = null;
    _notifySafe();

    try {
      final created = await _reviewService.submitReview(
        establishmentId: _placeId,
        fallbackUserName: fallbackName,
        rating: rating,
        comment: comment,
        photoBytes: _selectedPhotoBytes,
      );
      _reviews = [created, ..._reviews];
      _selectedPhoto = null;
      _selectedPhotoBytes = null;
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

  /// Clears the star-rating validation message (CO-06).
  void clearRatingError() {
    if (_ratingError == null && _errorMessage == null) return;
    _ratingError = null;
    _errorMessage = null;
    _notifySafe();
  }

  /// Clears the review-text validation message (CO-06).
  void clearCommentError() {
    if (_commentError == null && _errorMessage == null) return;
    _commentError = null;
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