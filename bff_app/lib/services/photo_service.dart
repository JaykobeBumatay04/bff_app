import 'dart:math';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/models.dart';
import 'base_service.dart';

class PhotoService extends BaseService {
  PhotoService([super.client]);

  static const bucket = 'photos';
  static const table = 'photos';
  static const maxBytes = 5 * 1024 * 1024;

  static const _mimeByExt = {
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'webp': 'image/webp',
  };

  String publicUrl(String storagePath) =>
      client.storage.from(bucket).getPublicUrl(storagePath);

  Photo _map(Map<String, dynamic> row) =>
      Photo.fromJson(row, url: publicUrl(row['storage_path'] as String));

  Future<List<Photo>> listByEstablishment(String establishmentId) async {
    final rows = await client
        .from(table)
        .select()
        .eq('establishment_id', establishmentId)
        .order('sort_order')
        .order('created_at');
    return rows.map(_map).toList();
  }

  Future<List<Photo>> listByMeal(String mealId) async {
    final rows = await client
        .from(table)
        .select()
        .eq('meal_id', mealId)
        .order('sort_order')
        .order('created_at');
    return rows.map(_map).toList();
  }

  Future<List<Photo>> listMine() async {
    final rows = await client
        .from(table)
        .select()
        .eq('uploaded_by', uid)
        .order('created_at', ascending: false);
    return rows.map(_map).toList();
  }

  /// First photo per establishment, keyed by establishment id (for list thumbnails).
  Future<Map<String, Photo>> coversForEstablishments(List<String> ids) async {
    if (ids.isEmpty) return {};
    final rows = await client
        .from(table)
        .select()
        .inFilter('establishment_id', ids)
        .order('sort_order')
        .order('created_at');
    final covers = <String, Photo>{};
    for (final r in rows) {
      final p = _map(r);
      covers.putIfAbsent(p.establishmentId!, () => p);
    }
    return covers;
  }

  /// Uploads raw image bytes to the `photos` storage bucket under `{uid}/...`
  /// and returns the storage path (e.g. to save in `reviews.photo_path` or
  /// `submissions.photo_path`).
  Future<String> uploadFile({
    required Uint8List bytes,
    required String extension, // jpg, jpeg, png, webp
  }) async {
    final ext = extension.toLowerCase().replaceAll('.', '');
    final mime = _mimeByExt[ext];
    if (mime == null) throw ArgumentError('Unsupported image type: $ext');
    if (bytes.length > maxBytes) throw ArgumentError('Image exceeds 5 MB');

    final path = '$uid/${DateTime.now().microsecondsSinceEpoch}_${_rand()}.$ext';
    await client.storage
        .from(bucket)
        .uploadBinary(path, bytes, fileOptions: FileOptions(contentType: mime));
    return path;
  }

  /// Removes a stored file by its storage path in the `photos` bucket.
  Future<void> deleteFile(String storagePath) async {
    await client.storage.from(bucket).remove([storagePath]);
  }

  /// Uploads bytes to storage, then inserts the row. Rolls back the file if the
  /// insert fails. Attach to an establishment, a meal, or both.
  Future<Photo> upload({
    required Uint8List bytes,
    required String extension, // jpg, jpeg, png, webp
    String? establishmentId,
    String? mealId,
    String caption = '',
    int sortOrder = 0,
  }) async {
    if (establishmentId == null && mealId == null) {
      throw ArgumentError('Provide establishmentId or mealId');
    }

    final path = await uploadFile(bytes: bytes, extension: extension);

    try {
      final row = await client
          .from(table)
          .insert({
            'establishment_id': establishmentId,
            'meal_id': mealId,
            'uploaded_by': uid,
            'storage_path': path,
            'caption': caption,
            'sort_order': sortOrder,
          })
          .select()
          .single();
      return _map(row);
    } catch (_) {
      await deleteFile(path);
      rethrow;
    }
  }

  Future<Photo> update(String id, {String? caption, int? sortOrder}) async {
    final patch = <String, dynamic>{
      'caption': ?caption,
      'sort_order': ?sortOrder,
    };
    final row =
        await client.from(table).update(patch).eq('id', id).select().single();
    return _map(row);
  }

  /// Deletes the row, then the file. Owner or admin (RLS).
  Future<void> delete(Photo photo) async {
    await client.from(table).delete().eq('id', photo.id);
    await client.storage.from(bucket).remove([photo.storagePath]);
  }

  static String _rand() =>
      Random.secure().nextInt(1 << 32).toRadixString(36);
}