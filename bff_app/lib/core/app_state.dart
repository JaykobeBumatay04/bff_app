import 'package:flutter/foundation.dart';

import '../data/sample_data.dart';
import '../features/account/auth_service.dart';

/// Small in-memory app state shared across screens.
///
/// Answers are kept per user (keyed by email) for the app session.
/// Swap for shared_preferences / Supabase later to survive restarts.
class AppState extends ChangeNotifier {
  AppState._();

  static final AppState instance = AppState._();

  /// Key used when nobody is signed in (e.g. opening a route directly
  /// during development).
  static const String guestKey = '_guest';

  // ---- User ----

  AuthUser? get currentUser => AuthService.instance.currentUser;

  /// Key for per-user state below.
  String get userKey => currentUser?.email ?? guestKey;

  /// Clears the signed-in user.
  Future<void> signOut() async {
    await AuthService.instance.signOut();
    notifyListeners();
  }

  // ---- Location (KB-05) ----

  final Map<String, bool> _locationAllowed = {};

  /// The user's answer to the location dialog, or null if never asked.
  bool? locationAllowed(String userKey) => _locationAllowed[userKey];

  void setLocationAllowed(String userKey, bool allowed) {
    if (_locationAllowed[userKey] == allowed) return;
    _locationAllowed[userKey] = allowed;
    notifyListeners();
  }

  // ---- Notifications (KB-08, KB-09) ----

  /// Notification ids each user has opened.
  final Map<String, Set<String>> _readNotifications = {};

  /// Users who have visited the Notifications screen.
  final Set<String> _notificationsVisited = {};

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
