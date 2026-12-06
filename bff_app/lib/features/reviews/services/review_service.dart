import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/review.dart';

/// Error thrown when [ReviewService] fails to load or save reviews
class ReviewServiceException implements Exception {
  const ReviewServiceException(this.message);

  final String message;

  @override
  String toString() => 'ReviewServiceException: $message';
}

class ReviewService {
  ReviewService();

  static final ReviewService instance = ReviewService();

  SupabaseClient get _client => Supabase.instance.client;

  // Keeps newly attached photos visible in the list during the current session
  // until a photo column and Storage bucket is added.
  final Map<String, Uint8List> _sessionPhotosByReviewId = {};

  /// Fetches the real establishment name from `public.establishments` by ID.
  Future<String> fetchPlaceName(String establishmentId, {String? fallbackName}) async {
    final key = establishmentId.trim();
    if (key.isEmpty) {
      return (fallbackName != null && fallbackName.trim().isNotEmpty)
          ? fallbackName.trim()
          : 'Establishment';
    }

    try {
      final row = await _client
          .from('establishments')
          .select('name')
          .eq('id', key)
          .maybeSingle();

      final dbName = row?['name']?.toString().trim() ?? '';
      if (dbName.isNotEmpty) {
        return dbName;
      }
    } catch (_) {
    }

    if (fallbackName != null && fallbackName.trim().isNotEmpty) {
      return fallbackName.trim();
    }
    return 'Establishment';
  }

  /// Fetches all reviews for [establishmentId] and joins `profiles(name)` via `user_id`
  Future<List<Review>> fetchReviews(String establishmentId) async {
    final key = establishmentId.trim();
    if (key.isEmpty) return const [];

    try {
      final rows = await _client
          .from('reviews')
          .select('id, establishment_id, user_id, rating, comment, created_at, profiles(name)')
          .eq('establishment_id', key)
          .order('created_at', ascending: false);

      final reviews = <Review>[];
      for (final item in rows) {
        final reviewId = item['id']?.toString().trim() ?? '';
        final parsed = Review.tryFromJson(
          item,
          cachedPhotoBytes: _sessionPhotosByReviewId[reviewId],
        );
        if (parsed != null) {
          reviews.add(parsed);
        }
      }
      return reviews;
    } on PostgrestException catch (e) {
      throw ReviewServiceException(e.message);
    } catch (_) {
      throw const ReviewServiceException('Failed to load reviews from Supabase.');
    }
  }

  Future<Review> submitReview({
    required String establishmentId,
    required String fallbackUserName,
    required int rating,
    required String comment,
    Uint8List? photoBytes,
  }) async {
    final key = establishmentId.trim();
    if (key.isEmpty) {
      throw const ReviewServiceException('Missing establishment ID.');
    }

    final authUser = _client.auth.currentUser;
    if (authUser == null) {
      throw const ReviewServiceException('Please sign in to submit a review.');
    }

    try {
      final inserted = await _client
          .from('reviews')
          .insert({
            'establishment_id': key,
            'user_id': authUser.id,
            'rating': rating.clamp(1, 5),
            'comment': comment.trim(),
          })
          .select('id, establishment_id, user_id, rating, comment, created_at, profiles(name)')
          .single();

      final newId = inserted['id']?.toString().trim() ?? '';
      if (newId.isNotEmpty && photoBytes != null && photoBytes.isNotEmpty) {
        _sessionPhotosByReviewId[newId] = photoBytes;
      }

      String joinedName = '';
      final profile = inserted['profiles'];
      if (profile is Map<String, dynamic>) {
        joinedName = profile['name']?.toString().trim() ?? '';
      }

      return Review(
        id: newId,
        establishmentId: key,
        userId: authUser.id,
        userName: joinedName.isNotEmpty ? joinedName : fallbackUserName,
        rating: rating.clamp(1, 5),
        comment: comment.trim(),
        photoBytes: photoBytes,
        createdAt: DateTime.tryParse(inserted['created_at']?.toString() ?? '') ?? DateTime.now(),
      );
    } on PostgrestException catch (e) {
      throw ReviewServiceException(e.message);
    } catch (_) {
      throw const ReviewServiceException('Could not save your review. Please try again.');
    }
  }
}