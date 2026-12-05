import '../core/widgets/status_badge.dart' show SubmissionStatus;

/// An update about one of the user's submissions (KB-08).
///
/// Built from sample data, or from a `public.notifications` row with
/// [AppNotification.fromMap].
class AppNotification {
  const AppNotification({
    required this.id,
    required this.status,
    required this.title,
    required this.message,
    required this.time,
    this.unread = false,
    this.userId,
    this.submissionId,
    this.createdAt,
  });

  /// Builds a notification from a `public.notifications` row.
  factory AppNotification.fromMap(Map<String, dynamic> map) {
    final createdAt = DateTime.tryParse(map['created_at'] as String? ?? '')?.toLocal();
    return AppNotification(
      id: map['id'] as String,
      userId: map['user_id'] as String?,
      submissionId: map['submission_id'] as String?,
      status: _statusFrom(map['status'] as String?),
      title: map['title'] as String? ?? '',
      message: map['message'] as String? ?? '',
      unread: map['unread'] as bool? ?? true,
      createdAt: createdAt,
      time: createdAt == null ? '' : relativeTime(createdAt),
    );
  }

  final String id;

  /// Picks the icon and its color.
  final SubmissionStatus status;
  final String title;
  final String message;

  /// Relative time shown on the right, e.g. '2h', '1d'.
  final String time;

  /// Unread when loaded. Reading it later is tracked in NotificationController.
  final bool unread;

  /// Owner of the notification. Null for sample data.
  final String? userId;

  /// The submission this is about. Null for sample data.
  final String? submissionId;

  /// When the notification was created. Null for sample data.
  final DateTime? createdAt;

  static SubmissionStatus _statusFrom(String? value) => switch (value) {
        'approved' => SubmissionStatus.approved,
        'changes_requested' => SubmissionStatus.changesRequested,
        'rejected' => SubmissionStatus.rejected,
        _ => SubmissionStatus.pending,
      };

  /// Short relative time, e.g. 'now', '5m', '2h', '3d', '2w', '4mo', '1y'.
  static String relativeTime(DateTime time, {DateTime? now}) {
    final diff = (now ?? DateTime.now()).difference(time);
    if (diff.inMinutes < 1) return 'now';
    if (diff.inHours < 1) return '${diff.inMinutes}m';
    if (diff.inDays < 1) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    if (diff.inDays < 30) return '${diff.inDays ~/ 7}w';
    if (diff.inDays < 365) return '${diff.inDays ~/ 30}mo';
    return '${diff.inDays ~/ 365}y';
  }
}
