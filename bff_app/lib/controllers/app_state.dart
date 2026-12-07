import 'package:flutter/foundation.dart';

import 'package:bff_app/core/utils/sample_data.dart';
import 'package:bff_app/controllers/auth_controller.dart';
import 'package:bff_app/models/auth_user.dart';
import 'package:bff_app/controllers/home_controller.dart';
import 'package:bff_app/controllers/notification_controller.dart';

/// Shared app state, kept for code that already uses it.
///
/// The logic now lives in [AuthController], [HomeController] and
/// [NotificationController]; this class only forwards to them, and notifies
/// its listeners whenever Home or Notifications state changes. New screens
/// should read from those controllers directly.
class AppState extends ChangeNotifier {
  AppState._() {
    _home.addListener(notifyListeners);
    _notifications.addListener(notifyListeners);
  }

  static final AppState instance = AppState._();

  /// Key used when nobody is signed in (e.g. opening a route directly
  /// during development).
  static const String guestKey = AuthController.guestKey;

  final AuthController _auth = AuthController();
  HomeController get _home => HomeController.instance;
  NotificationController get _notifications => NotificationController.instance;

  // ---- User ----

  AuthUser? get currentUser => _auth.currentUser;

  /// Key for per-user state below.
  String get userKey => _auth.userKey;

  /// Clears the signed-in user.
  Future<void> signOut() async {
    await _auth.signOut();
    notifyListeners();
  }

  // ---- Location (KB-05) ----

  /// The user's answer to the location dialog, or null if never asked.
  bool? locationAllowed(String userKey) => _home.locationAllowed(userKey);

  void setLocationAllowed(String userKey, bool allowed) => _home.setLocationAllowed(userKey, allowed);

  // ---- Notifications (KB-08, KB-09) ----

  List<AppNotification> notifications(String userKey) => _notifications.notifications(userKey);

  bool isUnread(String userKey, AppNotification notification) => _notifications.isUnread(userKey, notification);

  void markRead(String userKey, AppNotification notification) => _notifications.markRead(userKey, notification);

  /// Whether Home's bell shows the dot: there is something unread and the
  /// user hasn't opened Notifications since.
  bool showBellDot(String userKey) => _notifications.showBellDot(userKey);

  void markNotificationsVisited(String userKey) => _notifications.markNotificationsVisited(userKey);
}
