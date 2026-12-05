import '../utils/enums.dart';
import '../utils/json_utils.dart';

/// An update about one of the user's submissions (KB-08).
class AppNotification {
  const AppNotification({
    required this.id,
    this.userId = '',
    this.submissionId,
    required this.status,
    required this.title,
    required this.message,
    this.time = '',
    this.unread = true,
    this.createdAt,
  });

  final String id;
  final String userId;
  final String? submissionId;

  /// Picks the icon and its color.
  final SubmissionStatus status;
  final String title;
  final String message;

  /// Relative time shown on the right, e.g. '2h', '1d'.
  final String time;

  /// Unread when loaded. Reading it later is tracked in NotificationController.
  final bool unread;
  final DateTime? createdAt;

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final created = json['created_at'] != null
        ? parseDate(json['created_at'])
        : null;

    return AppNotification(
      id: json['id'] as String,
      userId: (json['user_id'] as String?) ?? '',
      submissionId: json['submission_id'] as String?,
      status: SubmissionStatus.fromDb(json['status'] as String),
      title: json['title'] as String,
      message: json['message'] as String,
      time: (json['time'] as String?) ??
          (created != null ? _formatRelativeTime(created) : ''),
      unread: (json['unread'] as bool?) ?? true,
      createdAt: created,
    );
  }

  AppNotification copyWith({
    String? id,
    String? userId,
    String? submissionId,
    SubmissionStatus? status,
    String? title,
    String? message,
    String? time,
    bool? unread,
    DateTime? createdAt,
  }) =>
      AppNotification(
        id: id ?? this.id,
        userId: userId ?? this.userId,
        submissionId: submissionId ?? this.submissionId,
        status: status ?? this.status,
        title: title ?? this.title,
        message: message ?? this.message,
        time: time ?? this.time,
        unread: unread ?? this.unread,
        createdAt: createdAt ?? this.createdAt,
      );

  static String _formatRelativeTime(DateTime dateTime) {
    final diff = DateTime.now().difference(dateTime);
    if (diff.inMinutes < 1) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    final weeks = (diff.inDays / 7).floor();
    return '${weeks}w';
  }
}