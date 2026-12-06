import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/models.dart';
import 'base_service.dart';

class NotificationService extends BaseService {
  NotificationService([super.client]);

  Future<List<AppNotification>> listMine({bool unreadOnly = false, int limit = 50}) async {
    var q = client.from(Db.notifications).select().eq('user_id', uid);
    if (unreadOnly) q = q.eq('unread', true);
    final rows = await q.order('created_at', ascending: false).limit(limit);
    return rows.map(AppNotification.fromJson).toList();
  }

  Future<int> unreadCount() async {
    final res = await client
        .from(Db.notifications)
        .select('id')
        .eq('user_id', uid)
        .eq('unread', true)
        .count(CountOption.exact);
    return res.count;
  }

  /// Live stream of the current user's notifications, newest first.
  Stream<List<AppNotification>> watchMine() {
    return client
        .from(Db.notifications)
        .stream(primaryKey: ['id'])
        .eq('user_id', uid)
        .order('created_at', ascending: false)
        .map((rows) => rows.map(AppNotification.fromJson).toList());
  }

  Future<void> markRead(String id) async {
    await client.from(Db.notifications).update({'unread': false}).eq('id', id);
  }

  Future<void> markAllRead() async {
    await client
        .from(Db.notifications)
        .update({'unread': false})
        .eq('user_id', uid)
        .eq('unread', true);
  }

  /// Admin only (RLS).
  Future<AppNotification> create({
    required String userId,
    String? submissionId,
    required SubmissionStatus status,
    required String title,
    required String message,
  }) async {
    final row = await client
        .from(Db.notifications)
        .insert({
          'user_id': userId,
          'submission_id': submissionId,
          'status': status.value,
          'title': title,
          'message': message,
        })
        .select()
        .single();
    return AppNotification.fromJson(row);
  }
}
