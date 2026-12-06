import '../models/models.dart';
import 'base_service.dart';

class SavedItemService extends BaseService {
  SavedItemService([super.client]);

  Future<List<SavedItem>> listMine() async {
    final rows = await client
        .from(Db.savedItems)
        .select()
        .eq('user_id', uid)
        .order('created_at', ascending: false);
    return rows.map(SavedItem.fromJson).toList();
  }

  Future<List<SavedItem>> listSavedEstablishments() async {
    final rows = await client
        .from(Db.savedItems)
        .select()
        .eq('user_id', uid)
        .not(Db.establishmentFk, 'is', null)
        .order('created_at', ascending: false);
    return rows.map(SavedItem.fromJson).toList();
  }

  Future<List<SavedItem>> listSavedMeals() async {
    final rows = await client
        .from(Db.savedItems)
        .select()
        .eq('user_id', uid)
        .not('meal_id', 'is', null)
        .order('created_at', ascending: false);
    return rows.map(SavedItem.fromJson).toList();
  }

  Future<bool> isEstablishmentSaved(String establishmentId) async {
    final row = await client
        .from(Db.savedItems)
        .select('id')
        .eq('user_id', uid)
        .eq(Db.establishmentFk, establishmentId)
        .limit(1)
        .maybeSingle();
    return row != null;
  }

  Future<bool> isMealSaved(String mealId) async {
    final row = await client
        .from(Db.savedItems)
        .select('id')
        .eq('user_id', uid)
        .eq('meal_id', mealId)
        .limit(1)
        .maybeSingle();
    return row != null;
  }

  Future<SavedItem> saveEstablishment(String establishmentId) async {
    final existing = await client
        .from(Db.savedItems)
        .select()
        .eq('user_id', uid)
        .eq(Db.establishmentFk, establishmentId)
        .limit(1)
        .maybeSingle();
    if (existing != null) return SavedItem.fromJson(existing);

    final row = await client
        .from(Db.savedItems)
        .insert({'user_id': uid, Db.establishmentFk: establishmentId})
        .select()
        .single();
    return SavedItem.fromJson(row);
  }

  Future<SavedItem> saveMeal(String mealId) async {
    final existing = await client
        .from(Db.savedItems)
        .select()
        .eq('user_id', uid)
        .eq('meal_id', mealId)
        .limit(1)
        .maybeSingle();
    if (existing != null) return SavedItem.fromJson(existing);

    final row = await client
        .from(Db.savedItems)
        .insert({'user_id': uid, 'meal_id': mealId})
        .select()
        .single();
    return SavedItem.fromJson(row);
  }

  Future<void> unsaveEstablishment(String establishmentId) async {
    await client
        .from(Db.savedItems)
        .delete()
        .eq('user_id', uid)
        .eq(Db.establishmentFk, establishmentId);
  }

  Future<void> unsaveMeal(String mealId) async {
    await client
        .from(Db.savedItems)
        .delete()
        .eq('user_id', uid)
        .eq('meal_id', mealId);
  }

  /// Returns the new saved state.
  Future<bool> toggleEstablishment(String establishmentId) async {
    if (await isEstablishmentSaved(establishmentId)) {
      await unsaveEstablishment(establishmentId);
      return false;
    }
    await saveEstablishment(establishmentId);
    return true;
  }

  Future<bool> toggleMeal(String mealId) async {
    if (await isMealSaved(mealId)) {
      await unsaveMeal(mealId);
      return false;
    }
    await saveMeal(mealId);
    return true;
  }
}
