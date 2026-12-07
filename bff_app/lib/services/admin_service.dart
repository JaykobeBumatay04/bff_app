import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:bff_app/services/supabase_client.dart';

/// Supabase queries used by the admin review queue ([AdminState]).
class AdminService {
  AdminService._();

  static final AdminService instance = AdminService._();

  /// Whether Supabase has been initialized for this run.
  bool get isReady => isSupabaseInitialized;

  /// The signed-in reviewer's auth id, if any.
  String? get currentUserId => supabase.auth.currentUser?.id;

  Future<List<Map<String, dynamic>>> fetchPendingSubmissions() async {
    return await supabase
        .from('submissions')
        .select(
          'id, establishment_id, place_name, submitted_by, type, status, payload, created_at, '
          'submitter:profiles!submitted_by(name)',
        )
        .eq('status', 'pending')
        .order('created_at', ascending: false);
  }

  Future<List<Map<String, dynamic>>> fetchReviewedSince(String startOfDayUtc) async {
    return await supabase
        .from('submissions')
        .select('status')
        .inFilter('status', ['approved', 'rejected'])
        .gte('reviewed_at', startOfDayUtc);
  }

  /// Calls [rpcName]; returns true if it ran. If the RPC is not created in
  /// the schema yet (PGRST202), runs [fallback] instead and returns false.
  Future<bool> runWithRpcFallback({
    required String rpcName,
    required Map<String, dynamic> rpcParams,
    required Future<void> Function() fallback,
  }) async {
    try {
      await supabase.rpc(rpcName, params: rpcParams);
      return true;
    } on PostgrestException catch (e) {
      // PGRST202 = RPC not created in schema yet; fall back to direct table queries.
      if (e.code == 'PGRST202') {
        await fallback();
        return false;
      } else {
        rethrow;
      }
    }
  }

  Future<Map<String, dynamic>?> fetchSubmissionEstablishmentId(String submissionId) async {
    return await supabase
        .from('submissions')
        .select('establishment_id')
        .eq('id', submissionId)
        .maybeSingle();
  }

  Future<Map<String, dynamic>?> fetchEstablishmentCoords(String establishmentId) async {
    return await supabase
        .from('establishments')
        .select('lat, lng')
        .eq('id', establishmentId)
        .maybeSingle();
  }

  Future<Map<String, dynamic>?> findEstablishmentByName(String placeName) async {
    return await supabase
        .from('establishments')
        .select('id')
        .ilike('name', placeName)
        .limit(1)
        .maybeSingle();
  }

  Future<Map<String, dynamic>> insertEstablishment(Map<String, dynamic> values) async {
    return await supabase
        .from('establishments')
        .insert(values)
        .select('id')
        .single();
  }

  Future<void> updateEstablishment(String establishmentId, Map<String, dynamic> updates) async {
    await supabase.from('establishments').update(updates).eq('id', establishmentId);
  }

  Future<List<Map<String, dynamic>>> fetchMealNames(String establishmentId) async {
    return await supabase
        .from('meals')
        .select('name')
        .eq('establishment_id', establishmentId);
  }

  Future<Map<String, dynamic>?> findMealByName(String establishmentId, String name) async {
    return await supabase
        .from('meals')
        .select('id, price')
        .eq('establishment_id', establishmentId)
        .ilike('name', name)
        .maybeSingle();
  }

  Future<void> insertMeal(Map<String, dynamic> values) async {
    await supabase.from('meals').insert(values);
  }

  Future<void> updateMeal(Object mealId, Map<String, dynamic> updates) async {
    await supabase
        .from('meals')
        .update(updates)
        .eq('id', mealId);
  }

  Future<void> updateSubmission(String submissionId, Map<String, dynamic> updates) async {
    await supabase.from('submissions').update(updates).eq('id', submissionId);
  }

  Future<void> insertNotification(Map<String, dynamic> values) async {
    await supabase.from('notifications').insert(values);
  }
}
