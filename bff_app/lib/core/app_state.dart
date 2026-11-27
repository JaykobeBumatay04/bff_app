import 'package:flutter/foundation.dart';

/// Small in-memory app state shared across screens.
///
/// Answers are kept per user (keyed by email) for the app session.
/// Swap for shared_preferences / Supabase later to survive restarts.
class AppState extends ChangeNotifier {
  AppState._();

  static final AppState instance = AppState._();

  final Map<String, bool> _locationAllowed = {};

  /// The user's answer to the location dialog, or null if never asked.
  bool? locationAllowed(String userKey) => _locationAllowed[userKey];

  void setLocationAllowed(String userKey, bool allowed) {
    if (_locationAllowed[userKey] == allowed) return;
    _locationAllowed[userKey] = allowed;
    notifyListeners();
  }
}
