import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/models.dart';
import 'base_service.dart';
import 'notification_service.dart';

class SubmissionService extends BaseService {
  SubmissionService([super.client]) : _notifications = NotificationService(client);

  final NotificationService _notifications;

  // ---- Users ----

  Future<Submission> submit({
    String? establishmentId,
    required String establishmentName,
    required SubmissionType type,
    required List<SubmissionDiffRow> payload,
    String? photoPath,
  }) async {
    final row = await client
        .from(Db.submissions)
        .insert({
          Db.establishmentFk: establishmentId,
          'establishment_name': establishmentName,
          'submitted_by': uid,
          'type': type.value,
          'status': SubmissionStatus.pending.value,
          'payload': payload.map((e) => e.toJson()).toList(),
          'photo_path': ?photoPath,
        })
        .select()
        .single();
    return Submission.fromJson(row);
  }

  Future<List<Submission>> listMine({SubmissionStatus? status}) async {
    var q = client.from(Db.submissions).select().eq('submitted_by', uid);
    if (status != null) q = q.eq('status', status.value);
    final rows = await q.order('created_at', ascending: false);
    return rows.map(Submission.fromJson).toList();
  }

  Future<Submission?> getById(String id) async {
    final row =
        await client.from(Db.submissions).select().eq('id', id).maybeSingle();
    return row == null ? null : Submission.fromJson(row);
  }

  // ---- Admin only (RLS) ----

  Future<List<Submission>> listByStatus(
    SubmissionStatus status, {
    int limit = 100,
    int offset = 0,
  }) async {
    final rows = await client
        .from(Db.submissions)
        .select()
        .eq('status', status.value)
        .order('created_at', ascending: false)
        .range(offset, offset + limit - 1);
    return rows.map(Submission.fromJson).toList();
  }

  Future<List<Submission>> listReviewed({int limit = 100}) async {
    final rows = await client
        .from(Db.submissions)
        .select()
        .not('reviewed_at', 'is', null)
        .order('reviewed_at', ascending: false)
        .limit(limit);
    return rows.map(Submission.fromJson).toList();
  }

  Future<int> pendingCount() async {
    final res = await client
        .from(Db.submissions)
        .select('id')
        .eq('status', SubmissionStatus.pending.value)
        .count(CountOption.exact);
    return res.count;
  }

  /// Sets status, stamps reviewer, and notifies the submitter.
  Future<Submission> review(
    Submission submission, {
    required SubmissionStatus status,
    String? adminNote,
    bool notify = true,
  }) async {
    assert(status != SubmissionStatus.pending);

    final row = await client
        .from(Db.submissions)
        .update({
          'status': status.value,
          'admin_note': adminNote,
          'reviewed_by': uid,
          'reviewed_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', submission.id)
        .select()
        .single();
    final updated = Submission.fromJson(row);

    if (notify) {
      await _notifications.create(
        userId: submission.submittedBy,
        submissionId: submission.id,
        status: status,
        title: _title(status),
        message: _message(submission.placeName, status, adminNote),
      );
    }
    return updated;
  }

  Future<Submission> approve(Submission s, {String? note}) =>
      review(s, status: SubmissionStatus.approved, adminNote: note);

  Future<Submission> reject(Submission s, {String? note}) =>
      review(s, status: SubmissionStatus.rejected, adminNote: note);

  Future<Submission> requestChanges(Submission s, {required String note}) =>
      review(s, status: SubmissionStatus.changesRequested, adminNote: note);

  static String _title(SubmissionStatus s) => switch (s) {
        SubmissionStatus.approved => 'Submission approved',
        SubmissionStatus.rejected => 'Submission rejected',
        SubmissionStatus.changesRequested => 'Changes requested',
        SubmissionStatus.pending => 'Submission received',
      };

  static String _message(String establishment, SubmissionStatus s, String? note) {
    final base = switch (s) {
      SubmissionStatus.approved => 'Your submission for $establishment was approved.',
      SubmissionStatus.rejected => 'Your submission for $establishment was rejected.',
      SubmissionStatus.changesRequested =>
        'Please update your submission for $establishment.',
      SubmissionStatus.pending => 'Your submission for $establishment is pending review.',
    };
    return (note == null || note.trim().isEmpty) ? base : '$base ${note.trim()}';
  }
}
