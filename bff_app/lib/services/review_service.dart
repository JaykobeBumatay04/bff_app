import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:bff_app/models/review.dart';

/// Error thrown when [ReviewService] fails to load or save reviews.
class ReviewServiceException implements Exception {
  const ReviewServiceException(this.message);

  final String message;

  @override
  String toString() => 'ReviewServiceException: $message';
}

/// Supabase-backed service for ratings & reviews.
class ReviewService {
  ReviewService();

  static final ReviewService instance = ReviewService();

  static const String photosBucket = 'photos';

  SupabaseClient get _client => Supabase.instance.client;

  /// The signed-in user's auth id, or '' when there is none or Supabase
  /// isn't initialized.
  static String get currentAuthUserId {
    try {
      return Supabase.instance.client.auth.currentUser?.id ?? '';
    } catch (_) {
      return '';
    }
  }

  String? _publicPhotoUrl(String? storagePath) {
    final clean = storagePath?.trim() ?? '';
    if (clean.isEmpty) return null;
    return _client.storage.from(photosBucket).getPublicUrl(clean);
  }

  Future<String> _uploadReviewPhoto({
    required String establishmentId,
    required String userId,
    required Uint8List bytes,
  }) async {
    final storagePath = '$userId/${DateTime.now().millisecondsSinceEpoch}.jpg';

    try {
      await _client.storage.from(photosBucket).uploadBinary(
            storagePath,
            bytes,
            fileOptions: const FileOptions(
              contentType: 'image/jpeg',
              upsert: true,
            ),
          );

      await _client.from('photos').insert({
        'establishment_id': establishmentId,
        'uploaded_by': userId,
        'storage_path': storagePath,
      });

      return storagePath;
    } on StorageException catch (e) {
      throw ReviewServiceException('Photo upload failed: ${e.message}');
    } on PostgrestException catch (e) {
      throw ReviewServiceException('Could not save photo record: ${e.message}');
    } catch (_) {
      throw const ReviewServiceException('Could not upload photo. Please try again.');
    }
  }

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

  /// Fetches reviews for [establishmentId] and attaches matching photos from `public.photos`.
  Future<List<Review>> fetchReviews(String establishmentId) async {
    final key = establishmentId.trim();
    if (key.isEmpty) return const [];

    try {
      final rows = await _client
          .from('reviews')
          .select('id, establishment_id, user_id, rating, comment, created_at, profiles(name)')
          .eq('establishment_id', key)
          .order('created_at', ascending: false);

      List<dynamic> photoRows = [];
      try {
        photoRows = await _client
            .from('photos')
            .select('id, uploaded_by, storage_path, created_at')
            .eq('establishment_id', key)
            .order('created_at', ascending: false);
      } catch (_) {}

      final usedPhotoIds = <String>{};
      final reviews = <Review>[];

      for (final item in rows) {
        final reviewUserId = item['user_id']?.toString().trim() ?? '';
        final reviewCreatedAt = DateTime.tryParse(item['created_at']?.toString() ?? '');
        String? matchedPath;

        if (reviewUserId.isNotEmpty && reviewCreatedAt != null) {
          String? bestPhotoId;
          Duration? bestDiff;

          for (final photo in photoRows) {
            final photoId = photo['id']?.toString().trim() ?? '';
            if (photoId.isEmpty || usedPhotoIds.contains(photoId)) continue;
            if (photo['uploaded_by']?.toString().trim() != reviewUserId) continue;

            final photoCreatedAt = DateTime.tryParse(photo['created_at']?.toString() ?? '');
            if (photoCreatedAt == null) continue;

            final diff = photoCreatedAt.difference(reviewCreatedAt).abs();
            if (diff <= const Duration(minutes: 2) && (bestDiff == null || diff < bestDiff)) {
              bestDiff = diff;
              bestPhotoId = photoId;
              matchedPath = photo['storage_path']?.toString().trim();
            }
          }

          if (bestPhotoId != null) {
            usedPhotoIds.add(bestPhotoId);
          }
        }

        final parsed = Review.tryFromJson(
          item,
          resolvedPhotoUrl: _publicPhotoUrl(matchedPath),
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

  /// Uploads optional photo to `'photos'`, inserts review into `public.reviews`,
  /// and returns the saved [Review].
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

    String? storagePath;
    if (photoBytes != null && photoBytes.isNotEmpty) {
      storagePath = await _uploadReviewPhoto(
        establishmentId: key,
        userId: authUser.id,
        bytes: photoBytes,
      );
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

      String joinedName = '';
      final profile = inserted['profiles'];
      if (profile is Map) {
        joinedName = profile['name']?.toString().trim() ?? '';
      }

      return Review(
        id: inserted['id']?.toString().trim() ?? '',
        establishmentId: key,
        userId: authUser.id,
        userName: joinedName.isNotEmpty ? joinedName : fallbackUserName,
        rating: rating.clamp(1, 5),
        comment: comment.trim(),
        photoUrl: _publicPhotoUrl(storagePath),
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