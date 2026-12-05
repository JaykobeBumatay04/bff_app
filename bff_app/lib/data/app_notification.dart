import '../core/widgets/status_badge.dart' show SubmissionStatus;

/// An update about one of the user's submissions (KB-08).
class AppNotification {
  const AppNotification({
    required this.id,
    required this.status,
    required this.title,
    required this.message,
    required this.time,
    this.unread = false,
  });

  final String id;

  /// Picks the icon and its color.
  final SubmissionStatus status;
  final String title;
  final String message;

  /// Relative time shown on the right, e.g. '2h', '1d'.
  final String time;

  /// Unread when loaded. Reading it later is tracked in NotificationController.
  final bool unread;
}
