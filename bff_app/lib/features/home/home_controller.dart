import 'package:flutter/foundation.dart';

import '../../data/sample_data.dart';
import '../account/auth_controller.dart';

/// Home's data: greeting name, the location answer and nearby places
/// (KB-05, KB-06, KB-07).
///
/// One shared instance, so location answers survive moving between screens.
/// Answers are kept per user (keyed by email) for the app session.
/// Swap for shared_preferences / Supabase later to survive restarts.
class HomeController extends ChangeNotifier {
  HomeController._();

  static final HomeController instance = HomeController._();

  final AuthController _auth = AuthController();

  final Map<String, bool> _locationAllowed = {};

  // ---- For the signed-in user (used by screens) ----

  String get _userKey => _auth.userKey;

  /// First word of the user's name, or 'there' when it's unknown.
  String get firstName {
    final name = _auth.currentUser?.name.trim() ?? '';
    return name.isEmpty ? 'there' : name.split(RegExp(r'\s+')).first;
  }

  /// KB-05: ask once per user, right after their first login.
  bool get needsLocationPrompt => locationAllowed(_userKey) == null;

  /// Until the user answers, Home shows the "on" layout behind the dialog.
  bool get locationOn => locationAllowed(_userKey) ?? true;

  /// Records the answer to the location dialog. Dismissing the first prompt
  /// ([allowed] is null) counts as "Don't allow" so it isn't asked again;
  /// dismissing a re-prompt keeps the earlier answer.
  void answerLocation(bool? allowed) {
    final previous = locationAllowed(_userKey);
    setLocationAllowed(_userKey, allowed ?? previous ?? false);
  }

  String get currentArea => sampleCurrentArea;

<<<<<<< Updated upstream
  // "Nearby places" (within 2 km) live in NearbyPlacesController, which uses
  // the Map's data and location source.
=======
  /// "Nearby places" (within 2 km).
  List<Establishment> get nearbyPlaces => sampleNearbyPlaces;
>>>>>>> Stashed changes

  /// "Browse by category" tiles, in display order.
  List<String> get categories => sampleCategories;

  // ---- Per user key (also what AppState delegates to) ----

  /// The user's answer to the location dialog, or null if never asked.
  bool? locationAllowed(String userKey) => _locationAllowed[userKey];

  void setLocationAllowed(String userKey, bool allowed) {
    if (_locationAllowed[userKey] == allowed) return;
    _locationAllowed[userKey] = allowed;
    notifyListeners();
  }
}
