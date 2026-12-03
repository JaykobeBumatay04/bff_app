import 'package:flutter/foundation.dart';

import '../../data/sample_data.dart';
import '../account/auth_controller.dart';

/// Notifications list, read state and Home's bell dot (KB-08, KB-09).
///
/// One shared instance, so read state survives moving between screens.
/// Read state is kept per user (keyed by email) for the app session.
class NotificationController extends ChangeNotifier {
  NotificationController._();

  static final NotificationController instance = NotificationController._();

  final AuthController _auth = AuthController();

  /// Notification ids each user has opened.
  final Map<String, Set<String>> _readNotifications = {};

  /// Users who have visited the Notifications screen.
  final Set<String> _notificationsVisited = {};

  // ---- For the signed-in user (used by screens) ----

  String get _userKey => _auth.userKey;

  List<AppNotification> get items => notifications(_userKey);

  bool unread(AppNotification notification) => isUnread(_userKey, notification);

  /// Whether Home's bell shows the dot.
  bool get bellDot => showBellDot(_userKey);

  void open(AppNotification notification) => markRead(_userKey, notification);

  void markVisited() => markNotificationsVisited(_userKey);

  // ---- Per user key (also what AppState delegates to) ----

  List<AppNotification> notifications(String userKey) => sampleNotifications[userKey] ?? const [];

  bool isUnread(String userKey, AppNotification notification) =>
      notification.unread && !(_readNotifications[userKey]?.contains(notification.id) ?? false);

  void markRead(String userKey, AppNotification notification) {
    if (!isUnread(userKey, notification)) return;
    (_readNotifications[userKey] ??= {}).add(notification.id);
    notifyListeners();
  }

  /// Whether Home's bell shows the dot: there is something unread and the
  /// user hasn't opened Notifications since.
  bool showBellDot(String userKey) =>
      !_notificationsVisited.contains(userKey) && notifications(userKey).any((n) => isUnread(userKey, n));

  void markNotificationsVisited(String userKey) {
    if (!_notificationsVisited.add(userKey)) return;
    notifyListeners();
  }
}
