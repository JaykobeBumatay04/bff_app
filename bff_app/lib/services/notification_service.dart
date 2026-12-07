import 'package:bff_app/models/app_notification.dart';
import 'package:bff_app/services/supabase_client.dart';

/// Reads and updates `public.notifications` (KB-08, KB-09).
///
/// The only place notifications talk to Supabase. Row-level security limits
/// both calls to the signed-in user's own rows.
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const String _columns = 'id, user_id, submission_id, status, title, message, unread, created_at';

  /// False when the app runs without SUPABASE_URL / SUPABASE_ANON_KEY; the
  /// controller then shows sample notifications instead.
  bool get isAvailable => isSupabaseInitialized;

  /// The signed-in user's notifications, newest first. Empty when nobody is
  /// signed in. Throws if the request fails.
  Future<List<AppNotification>> fetchForCurrentUser() async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return const [];

    final rows = await supabase
        .from('notifications')
        .select(_columns)
        .eq('user_id', userId)
        .order('created_at', ascending: false);

    return rows.map(AppNotification.fromMap).toList();
  }

  /// Marks one notification as read. Throws if the request fails.
  Future<void> markRead(String notificationId) async {
    await supabase.from('notifications').update({'unread': false}).eq('id', notificationId);
  }
}
