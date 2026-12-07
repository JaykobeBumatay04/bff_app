import 'package:flutter/material.dart';

import 'package:bff_app/core/theme/app_colors.dart';
import 'package:bff_app/core/theme/app_spacing.dart';
import 'package:bff_app/core/theme/app_text.dart';
import 'package:bff_app/views/widgets/bff_button.dart';

/// Confirmation dialog. Returns true for confirm, false or null for cancel.
/// Example: final ok = await showBffDialog(context, icon: Icons.location_on_outlined,
///   title: 'Allow BFF to access this device’s location?', cancelLabel: 'Don’t allow', confirmLabel: 'Allow');
Future<bool?> showBffDialog(
  BuildContext context, {
  IconData? icon,
  Color iconColor = AppColors.primary,
  Color iconBackground = AppColors.primaryLight,
  required String title,
  String? message,
  required String cancelLabel,
  required String confirmLabel,
  BffButtonKind confirmKind = BffButtonKind.primary,
}) {
  return showDialog<bool>(
    context: context,
    builder: (ctx) {
      return Dialog(
        backgroundColor: AppColors.surface,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSpacing.radiusLg)),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(color: iconBackground, shape: BoxShape.circle),
                  child: Icon(icon, size: 28, color: iconColor),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              Text(title, style: AppText.h3, textAlign: TextAlign.center),
              if (message != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(message, style: AppText.body.copyWith(color: AppColors.textMuted), textAlign: TextAlign.center),
              ],
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(child: BffButton(label: cancelLabel, kind: BffButtonKind.secondary, onPressed: () => Navigator.pop(ctx, false))),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: BffButton(label: confirmLabel, kind: confirmKind, onPressed: () => Navigator.pop(ctx, true))),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}
