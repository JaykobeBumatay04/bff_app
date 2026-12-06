import '../utils/enums.dart';
import '../utils/json_utils.dart';

/// Named AppNotification to avoid clashing with Flutter's Notification.
class AppNotification {
  final String id;
  final String userId;
  final String? submissionId;
  final SubmissionStatus status;
  final String title;
  final String message;
  final bool unread;
  final DateTime createdAt;

  const AppNotification({
    required this.id,
    required this.userId,
    this.submissionId,
    required this.status,
    required this.title,
    required this.message,
    this.unread = true,
    required this.createdAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) => AppNotification(
        id: json['id'] as String,
        userId: json['user_id'] as String,
        submissionId: json['submission_id'] as String?,
        status: SubmissionStatus.fromDb(json['status'] as String),
        title: json['title'] as String,
        message: json['message'] as String,
        unread: (json['unread'] as bool?) ?? true,
        createdAt: parseDate(json['created_at']),
      );
}
