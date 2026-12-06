import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/app_state.dart';
import '../../../data/place.dart';
import '../models/review.dart';
import '../services/review_service.dart';

/// Holds review list state, selected photo, and form submission logic.
class ReviewController extends ChangeNotifier {
  ReviewController({ReviewService? reviewService})
      : _reviewService = reviewService ?? ReviewService.instance;

  final ReviewService _reviewService;

  String _placeId = '';
  String _placeName = 'Establishment';
  List<Review> _reviews = const [];
  XFile? _selectedPhoto;
  Uint8List? _selectedPhotoBytes;
  bool _isLoading = false;
  bool _isSubmitting = false;
  bool _hasLoaded = false;
  String? _errorMessage;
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

  /// True when loaded cleanly with zero reviews (CO-07)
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

  /// Clears the currently selected photo.
  void clearSelectedPhoto() {
    if (_selectedPhoto == null && _selectedPhotoBytes == null) return;
    _selectedPhoto = null;
    _selectedPhotoBytes = null;
    _notifySafe();
  }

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

  /// Validates and saves a new review to Supabase. Returns true if saved.
  Future<bool> submitReview({
    required int rating,
    required String comment,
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

    final currentUser = AppState.instance.currentUser;
    final rawName = currentUser?.name.trim() ?? '';
    final userName = rawName.isNotEmpty ? rawName : 'Anonymous';
    final userEmail = currentUser?.email.trim() ?? '';

    _isSubmitting = true;
    _errorMessage = null;
    _notifySafe();

    try {
      final created = await _reviewService.submitReview(
        establishmentId: _placeId,
        userName: userName,
        userEmail: userEmail,
        rating: rating,
        comment: comment,
        photoBytes: _selectedPhotoBytes,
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