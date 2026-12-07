import 'package:flutter/foundation.dart';

import 'package:bff_app/core/utils/sample_data.dart';
import 'package:bff_app/controllers/auth_controller.dart';
import 'package:bff_app/services/notification_service.dart';

/// Notifications list, read state and Home's bell dot (KB-08, KB-09).
///
/// One shared instance, so read state survives moving between screens.
/// Loads from Supabase through [NotificationService]; when Supabase isn't
/// configured it shows the sample notifications instead.
class NotificationController extends ChangeNotifier {
  NotificationController._({NotificationService? service}) : _service = service ?? NotificationService.instance;

  static final NotificationController instance = NotificationController._();

  final NotificationService _service;
  final AuthController _auth = AuthController();

  bool get _useSupabase => _service.isAvailable;

  // ---- Loaded state (Supabase only) ----

  /// User whose list is in [_items]. State for anyone else is ignored, so a
  /// different account never sees the previous user's list.
  String? _loadedFor;
  List<AppNotification> _items = const [];
  bool _loaded = false;
  bool _fetching = false;
  String? _error;

  /// Notification ids each user has opened this session. Covers sample data,
  /// and shows a tap as read right away while Supabase saves it.
  final Map<String, Set<String>> _readNotifications = {};

  // ---- For the signed-in user (used by screens) ----

  String get _userKey => _auth.userKey;

  bool get _isCurrent => _loadedFor == _userKey;

  List<AppNotification> get items => notifications(_userKey);

  /// True until the first load for this user finishes (or fails).
  bool get isLoading => _useSupabase && !(_isCurrent && (_loaded || _error != null));

  /// Set when loading failed; show it with a Retry button.
  String? get error => _useSupabase && _isCurrent ? _error : null;

  bool unread(AppNotification notification) => isUnread(_userKey, notification);

  /// Whether Home's bell shows the dot: at least one unread notification.
  bool get bellDot => showBellDot(_userKey);

  /// Loads (or refreshes) the signed-in user's notifications. Call after the
  /// first frame, not during build. Never throws: failures set [error].
  Future<void> load() async {
    if (!_useSupabase) return;
    final userKey = _userKey;
    if (_fetching && _isCurrent) return;

    if (!_isCurrent) {
      _loadedFor = userKey;
      _items = const [];
      _loaded = false;
    }
    _fetching = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _service.fetchForCurrentUser();
      if (_loadedFor != userKey) return; // Signed in as someone else meanwhile.
      _items = result;
      _loaded = true;
    } catch (e) {
      if (_loadedFor != userKey) return;
      debugPrint('NotificationController.load failed: $e');
      _error = "Couldn't load notifications. Check your connection and try again.";
    } finally {
      if (_loadedFor == userKey) {
        _fetching = false;
        notifyListeners();
      }
    }
  }

  /// Marks [notification] read for the signed-in user. Shows as read
  /// immediately; Supabase is updated in the background.
  void open(AppNotification notification) => markRead(_userKey, notification);

  // ---- Per user key (also what AppState delegates to) ----

  List<AppNotification> notifications(String userKey) {
    if (!_useSupabase) return sampleNotifications[userKey] ?? const [];
    return _loadedFor == userKey ? _items : const [];
  }

  bool isUnread(String userKey, AppNotification notification) =>
      notification.unread && !(_readNotifications[userKey]?.contains(notification.id) ?? false);

  void markRead(String userKey, AppNotification notification) {
    if (!isUnread(userKey, notification)) return;
    final read = _readNotifications[userKey] ??= {};
    read.add(notification.id);
    notifyListeners();

    if (_useSupabase) _saveRead(read, notification.id);
  }

  Future<void> _saveRead(Set<String> read, String notificationId) async {
    try {
      await _service.markRead(notificationId);
    } catch (e) {
      // Show it as unread again so the list and bell stay accurate.
      debugPrint('NotificationController.markRead failed: $e');
      if (read.remove(notificationId)) notifyListeners();
    }
  }

  bool showBellDot(String userKey) => notifications(userKey).any((n) => isUnread(userKey, n));

  /// No longer affects the bell dot; kept so AppState's API stays the same.
  void markNotificationsVisited(String userKey) {}
}
