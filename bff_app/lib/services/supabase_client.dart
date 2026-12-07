import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  static const url = String.fromEnvironment('SUPABASE_URL');
  static const anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;
}

bool _supabaseInitialized = false;

bool get isSupabaseInitialized => _supabaseInitialized;

Future<void> initSupabaseIfConfigured() async {
  if (!SupabaseConfig.isConfigured || _supabaseInitialized) return;
  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.anonKey,
  );
  _supabaseInitialized = true;
}

SupabaseClient get supabase => Supabase.instance.client;
