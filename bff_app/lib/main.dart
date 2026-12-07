import 'package:flutter/material.dart';

import 'package:bff_app/core/routes.dart';
import 'package:bff_app/core/theme/app_theme.dart';
import 'package:bff_app/services/supabase_client.dart';
import 'package:bff_app/services/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initSupabaseIfConfigured();
  // Before the first route is built, so the auth guard sees a restored
  // session and a refresh keeps the user logged in.
  await AuthService.instance.restoreSession();
  runApp(const BffApp());
}

class BffApp extends StatelessWidget {
  const BffApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BFF',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: Routes.splash,
      // Every route goes through the auth guard (no `routes:` map, which
      // would bypass it).
      onGenerateRoute: Routes.onGenerateRoute,
      onGenerateInitialRoutes: Routes.onGenerateInitialRoutes,
    );
  }
}
