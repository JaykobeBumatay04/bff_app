import '../models/models.dart';
import 'base_service.dart';

enum EstablishmentSort { rating, newest, name }

class EstablishmentService extends BaseService {
  EstablishmentService([super.client]);

  Future<List<Establishment>> list({
    bool activeOnly = true,
    String? type,
    String? search,
    EstablishmentSort sort = EstablishmentSort.rating,
    int? limit,
    int offset = 0,
  }) async {
    var q = client.from(Db.EstablishmentsTable).select();
    if (activeOnly) q = q.eq('is_active', true);
    if (type != null && type.isNotEmpty) q = q.eq('type', type);
    if (search != null && search.trim().isNotEmpty) {
      final s = search.trim().replaceAll(',', ' ');
      q = q.or('name.ilike.%$s%,address.ilike.%$s%,type.ilike.%$s%');
    }

    final ordered = switch (sort) {
      EstablishmentSort.rating => q.order('rating', ascending: false).order('review_count', ascending: false),
      EstablishmentSort.newest => q.order('created_at', ascending: false),
      EstablishmentSort.name => q.order('name', ascending: true),
    };

    final rows = limit == null
        ? await ordered
        : await ordered.range(offset, offset + limit - 1);
    return rows.map(Establishment.fromJson).toList();
  }

  Future<Establishment?> getById(String id) async {
    final row =
        await client.from(Db.EstablishmentsTable).select().eq('id', id).maybeSingle();
    return row == null ? null : Establishment.fromJson(row);
  }

  Future<List<Establishment>> getByIds(List<String> ids) async {
    if (ids.isEmpty) return [];
    final rows = await client.from(Db.EstablishmentsTable).select().inFilter('id', ids);
    return rows.map(Establishment.fromJson).toList();
  }

  /// Distinct types, e.g. Karinderya, Food stall.
  Future<List<String>> listTypes() async {
    final rows =
        await client.from(Db.EstablishmentsTable).select('type').eq('is_active', true);
    return rows.map((r) => r['type'] as String).toSet().toList()..sort();
  }

  // ---- Admin only (RLS) ----

  Future<Establishment> create(Establishment Establishment) async {
    final row = await client
        .from(Db.EstablishmentsTable)
        .insert(Establishment.toWriteJson())
        .select()
        .single();
    return Establishment.fromJson(row);
  }

  Future<Establishment> update(Establishment Establishment) async {
    final row = await client
        .from(Db.EstablishmentsTable)
        .update({...Establishment.toWriteJson(), 'updated_at': DateTime.now().toUtc().toIso8601String()})
        .eq('id', Establishment.id)
        .select()
        .single();
    return Establishment.fromJson(row);
  }

  Future<void> setActive(String id, bool active) async {
    await client.from(Db.EstablishmentsTable).update({
      'is_active': active,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', id);
  }

  Future<void> delete(String id) async {
    await client.from(Db.EstablishmentsTable).delete().eq('id', id);
  }
}
