import 'package:bff_app/services/supabase_client.dart';

/// Supabase queries used by the Contribute flow ([ContributeState]).
class SubmissionService {
  SubmissionService._();

  static final SubmissionService instance = SubmissionService._();

  /// Whether Supabase has been initialized for this run.
  bool get isReady => isSupabaseInitialized;

  /// The signed-in user's auth id, if any.
  String? get currentUserId => supabase.auth.currentUser?.id;

  Future<List<Map<String, dynamic>>> fetchEstablishments() async {
    return await supabase
        .from('establishments')
        .select('*')
        .order('name', ascending: true);
  }

  Future<List<Map<String, dynamic>>> fetchMeals() async {
    return await supabase
        .from('meals')
        .select('id, establishment_id, name, price')
        .order('name', ascending: true);
  }

  Future<List<Map<String, dynamic>>> fetchMySubmissions(String userId) async {
    return await supabase
        .from('submissions')
        .select(
          'id, establishment_id, place_name, type, status, payload, admin_note, created_at',
        )
        .eq('submitted_by', userId)
        .order('created_at', ascending: false);
  }

  Future<void> resubmit(String submissionId, Map<String, dynamic> values) async {
    await supabase.from('submissions').update(values).eq('id', submissionId);
  }

  Future<void> insertSubmission(Map<String, dynamic> values) async {
    await supabase.from('submissions').insert(values);
  }

  Future<Map<String, dynamic>?> fetchMySubmission(String id, String userId) async {
    return await supabase
        .from('submissions')
        .select(
          'id, establishment_id, place_name, type, status, payload, admin_note, created_at',
        )
        .eq('id', id)
        .eq('submitted_by', userId)
        .maybeSingle();
  }
}
