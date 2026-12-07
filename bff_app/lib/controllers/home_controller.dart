import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bff_app/core/utils/sample_data.dart';
import 'package:bff_app/controllers/auth_controller.dart';
import 'package:bff_app/controllers/location_controller.dart';

/// Home's data: greeting name, the location answer and nearby places
/// (KB-05, KB-06, KB-07).
///
/// One shared instance, so location answers survive moving between screens.
/// Answers are kept per user (keyed by email) and saved with
/// shared_preferences, so they also survive app restarts and browser refresh.
class HomeController extends ChangeNotifier {
  HomeController._();

  static final HomeController instance = HomeController._();

  /// Prefix of the shared_preferences key; the user key follows it.
  static const String _prefsKeyPrefix = 'kb05_location_allowed:';

  final AuthController _auth = AuthController();

  final Map<String, bool> _locationAllowed = {};

  /// User keys whose saved answer has already been read from storage.
  final Set<String> _restored = {};

  // ---- For the signed-in user (used by screens) ----

  String get _userKey => _auth.userKey;

  /// First word of the signed-in user's name, or their email's name part
  /// when the profile has no name. Home only renders for a signed-in user.
  String get firstName {
    final user = _auth.currentUser;
    final name = user?.name.trim() ?? '';
    if (name.isNotEmpty) return name.split(RegExp(r'\s+')).first;
    return user?.email.split('@').first ?? '';
  }

  /// Forgets in-memory answers so the next restore reads storage again
  /// (tests).
  @visibleForTesting
  void resetForTest() {
    _locationAllowed.clear();
    _restored.clear();
  }

  /// Reads the signed-in user's saved location answer, if any. Call (and
  /// await) before checking [needsLocationPrompt]; storage is only read once
  /// per user per app run.
  Future<void> restoreLocationAnswer() async {
    final userKey = _userKey;
    if (_restored.contains(userKey)) return;
    bool? saved;
    try {
      final prefs = await SharedPreferences.getInstance();
      saved = prefs.getBool(_prefsKey(userKey));
    } catch (e) {
      // Storage unavailable: fall back to this session's in-memory answer.
      debugPrint('HomeController: could not read location answer: $e');
    }
    _restored.add(userKey);
    // An answer given during this run wins over the stored one.
    if (saved != null && _locationAllowed[userKey] == null) {
      _locationAllowed[userKey] = saved;
      notifyListeners();
    }
  }

  /// KB-05: ask once per user, right after their first login.
  bool get needsLocationPrompt => locationAllowed(_userKey) == null;

  /// True when the signed-in user said yes in our location dialog.
  bool get userAllowedLocation => locationAllowed(_userKey) == true;

  LocationController get _location => LocationController.instance;

  /// Session-wide device location; Home listens to it alongside this.
  Listenable get location => _location;

  /// Until the user answers, Home shows the "on" layout behind the dialog.
  ///
  /// "Location off" only when the user said No in our dialog, or the browser
  /// / OS refused getCurrentPosition and no position was found this session.
  /// Permission checks, timeouts and errors never turn it off.
  bool get locationOn => (locationAllowed(_userKey) ?? true) && !_location.isAccessDenied;

  /// Records the answer to the location dialog. Dismissing the first prompt
  /// ([allowed] is null) counts as "Don't allow" so it isn't asked again;
  /// dismissing a re-prompt keeps the earlier answer.
  void answerLocation(bool? allowed) {
    final previous = locationAllowed(_userKey);
    setLocationAllowed(_userKey, allowed ?? previous ?? false);
    // Saying yes again after the browser refused: ask the browser again.
    if (allowed == true && _location.isAccessDenied) {
      unawaited(_location.requestPermission());
    }
  }

  String get currentArea => sampleCurrentArea;

  // "Nearby places" (within 2 km) live in NearbyPlacesController, which uses
  // the Map's data and location source.

  /// "Browse by category" tiles, in display order.
  List<String> get categories => sampleCategories;

  // ---- Per user key (also what AppState delegates to) ----

  /// The user's answer to the location dialog, or null if never asked.
  bool? locationAllowed(String userKey) => _locationAllowed[userKey];

  /// Records the answer and saves it, so it survives app restarts.
  void setLocationAllowed(String userKey, bool allowed) {
    final changed = _locationAllowed[userKey] != allowed;
    _locationAllowed[userKey] = allowed;
    _restored.add(userKey);
    _saveLocationAnswer(userKey, allowed);
    if (changed) notifyListeners();
  }

  Future<void> _saveLocationAnswer(String userKey, bool allowed) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefsKey(userKey), allowed);
    } catch (e) {
      debugPrint('HomeController: could not save location answer: $e');
    }
  }

  /// Emails are compared case-insensitively, so key them in lowercase.
  static String _prefsKey(String userKey) => '$_prefsKeyPrefix${userKey.toLowerCase()}';
}
