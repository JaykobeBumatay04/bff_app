import '../models/models.dart';
import 'base_service.dart';

class ProfileService extends BaseService {
  ProfileService([super.client]);

  Future<Profile> getCurrent() async {
    final row = await client.from(Db.profiles).select().eq('id', uid).single();
    return Profile.fromJson(row);
  }

  Future<Profile?> getById(String id) async {
    final row =
        await client.from(Db.profiles).select().eq('id', id).maybeSingle();
    return row == null ? null : Profile.fromJson(row);
  }

  /// Admin only (RLS).
  Future<List<Profile>> listAll() async {
    final rows = await client
        .from(Db.profiles)
        .select()
        .order('created_at', ascending: false);
    return rows.map(Profile.fromJson).toList();
  }

  Future<Profile> updateName(String name) async {
    final row = await client
        .from(Db.profiles)
        .update({'name': name})
        .eq('id', uid)
        .select()
        .single();
    return Profile.fromJson(row);
  }

  Future<bool> isAdmin() async => (await getCurrent()).isAdmin;
}
