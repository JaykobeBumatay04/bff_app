import '../models/models.dart';
import 'base_service.dart';

class MealService extends BaseService {
  MealService([super.client]);

  Future<List<Meal>> listByEstablishment(
    String establishmentId, {
    bool availableOnly = false,
    String? category,
  }) async {
    var q = client.from(Db.meals).select().eq(Db.establishmentFk, establishmentId);
    if (availableOnly) q = q.eq('is_available', true);
    if (category != null) q = q.eq('category', category);
    final rows = await q.order('category').order('name');
    return rows.map(Meal.fromJson).toList();
  }

  Future<Meal?> getById(String id) async {
    final row = await client.from(Db.meals).select().eq('id', id).maybeSingle();
    return row == null ? null : Meal.fromJson(row);
  }

  Future<List<Meal>> getByIds(List<String> ids) async {
    if (ids.isEmpty) return [];
    final rows = await client.from(Db.meals).select().inFilter('id', ids);
    return rows.map(Meal.fromJson).toList();
  }

  Future<List<Meal>> search(String query, {double? maxPrice, int limit = 50}) async {
    var q = client
        .from(Db.meals)
        .select()
        .eq('is_available', true)
        .ilike('name', '%${query.trim()}%');
    if (maxPrice != null) q = q.lte('price', maxPrice);
    final rows = await q.order('price').limit(limit);
    return rows.map(Meal.fromJson).toList();
  }

  // ---- Admin only (RLS) ----

  Future<Meal> create(Meal meal) async {
    final row =
        await client.from(Db.meals).insert(meal.toWriteJson()).select().single();
    return Meal.fromJson(row);
  }

  Future<Meal> update(Meal meal) async {
    final row = await client
        .from(Db.meals)
        .update({...meal.toWriteJson(), 'updated_at': DateTime.now().toUtc().toIso8601String()})
        .eq('id', meal.id)
        .select()
        .single();
    return Meal.fromJson(row);
  }

  Future<void> setAvailable(String id, bool available) async {
    await client.from(Db.meals).update({
      'is_available': available,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', id);
  }

  Future<void> delete(String id) async {
    await client.from(Db.meals).delete().eq('id', id);
  }
}
