import '../models/models.dart';
import 'base_service.dart';

class ReviewService extends BaseService {
  ReviewService([super.client]);

  Future<List<Review>> listByEstablishment(String establishmentId, {int? limit, int offset = 0}) async {
    final q = client
        .from(Db.reviews)
        .select()
        .eq(Db.establishmentFk, establishmentId)
        .order('created_at', ascending: false);
    final rows =
        limit == null ? await q : await q.range(offset, offset + limit - 1);
    return rows.map(Review.fromJson).toList();
  }

  Future<List<Review>> listMine() async {
    final rows = await client
        .from(Db.reviews)
        .select()
        .eq('user_id', uid)
        .order('created_at', ascending: false);
    return rows.map(Review.fromJson).toList();
  }

  Future<Review?> getMine(String establishmentId) async {
    final row = await client
        .from(Db.reviews)
        .select()
        .eq(Db.establishmentFk, establishmentId)
        .eq('user_id', uid)
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();
    return row == null ? null : Review.fromJson(row);
  }

  Future<Review> create({
    required String establishmentId,
    required int rating,
    String comment = '',
    String? photoPath,
  }) async {
    assert(rating >= 1 && rating <= 5);
    final row = await client
        .from(Db.reviews)
        .insert({
          Db.establishmentFk: establishmentId,
          'user_id': uid,
          'rating': rating,
          'comment': comment,
          'photo_path': ?photoPath,
        })
        .select()
        .single();
    return Review.fromJson(row);
  }

  Future<Review> update(
    String id, {
    required int rating,
    String comment = '',
    String? photoPath,
  }) async {
    assert(rating >= 1 && rating <= 5);
    final row = await client
        .from(Db.reviews)
        .update({
          'rating': rating,
          'comment': comment,
          'photo_path': ?photoPath,
        })
        .eq('id', id)
        .select()
        .single();
    return Review.fromJson(row);
  }

  /// Owner or admin (RLS).
  Future<void> delete(String id) async {
    await client.from(Db.reviews).delete().eq('id', id);
  }
}
