import 'package:flutter/material.dart';

import 'package:bff_app/core/theme/app_spacing.dart';

/// BFF app bar: title on the left, optional back arrow and actions.
/// Colors, title style and bottom border come from the AppBarTheme.
///
/// [showBack] defaults to whether there is a screen to go back to.
/// [onBack] defaults to Navigator.maybePop.
class BffAppBar extends StatelessWidget implements PreferredSizeWidget {
  const BffAppBar({
    super.key,
    required this.title,
    this.actions,
    this.showBack,
    this.onBack,
  });

  final String title;
  final List<Widget>? actions;
  final bool? showBack;
  final VoidCallback? onBack;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final back = showBack ?? Navigator.canPop(context);

    return AppBar(
      automaticallyImplyLeading: false,
      leading: back
          ? IconButton(
              icon: const Icon(Icons.arrow_back),
              tooltip: 'Back',
              onPressed: onBack ?? () => Navigator.maybePop(context),
            )
          : null,
      // Mockups: title sits right after the arrow, or 16 from the edge.
      titleSpacing: back ? 0 : AppSpacing.screenPadding,
      title: Text(title),
      actions: actions,
    );
  }
}
