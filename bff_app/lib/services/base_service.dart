import 'package:supabase_flutter/supabase_flutter.dart';

/// DB names live here.
/// If you also rename the table/column in Postgres, change these two constants.
class Db {
  static const establishmentsTable = 'establishments';
  static const establishmentFk = 'establishment_id';

  static const profiles = 'profiles';
  static const meals = 'meals';
  static const reviews = 'reviews';
  static const savedItems = 'saved_items';
  static const submissions = 'submissions';
  static const notifications = 'notifications';
}

abstract class BaseService {
  BaseService([SupabaseClient? client]) : client = client ?? Supabase.instance.client;

  final SupabaseClient client;

  /// Throws if not signed in.
  String get uid {
    final id = client.auth.currentUser?.id;
    if (id == null) throw StateError('Not authenticated');
    return id;
  }
}
