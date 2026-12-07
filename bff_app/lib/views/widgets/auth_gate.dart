import 'package:flutter/material.dart';

import 'package:bff_app/controllers/app_state.dart';
import 'package:bff_app/core/theme/app_colors.dart';

/// Wraps every protected screen. The route guard already stops protected
/// routes from opening without a user; this is the second line: if the
/// session is gone by the time the screen builds (logged out in another tab,
/// token revoked), it renders nothing and sends the user to login, clearing
/// the history so Back can't return.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key, required this.builder, required this.loginRoute});

  final WidgetBuilder builder;
  final String loginRoute;

  @override
  Widget build(BuildContext context) {
    if (AppState.instance.currentUser != null) return builder(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil(loginRoute, (_) => false);
    });
    return const ColoredBox(color: AppColors.screen, child: SizedBox.expand());
  }
}
