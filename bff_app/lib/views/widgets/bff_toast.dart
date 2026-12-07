import 'package:flutter/material.dart';

import 'package:bff_app/core/theme/app_colors.dart';
import 'package:bff_app/core/theme/app_text.dart';

/// Dark toast at the bottom, e.g. "Saved to favorites".
void showBffToast(BuildContext context, String message, {IconData icon = Icons.check_circle_outline}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.textPrimary,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(milliseconds: 2500),
        content: Row(
          children: [
            Icon(icon, size: 18, color: const Color(0xFF8CE99A)),
            const SizedBox(width: 10),
            Expanded(child: Text(message, style: AppText.body.copyWith(color: Colors.white))),
          ],
        ),
      ),
    );
}
