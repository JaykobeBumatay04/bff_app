import 'package:flutter/material.dart';

import 'package:bff_app/core/theme/app_colors.dart';
import 'package:bff_app/core/theme/app_spacing.dart';
import 'package:bff_app/core/theme/app_text.dart';

enum BffButtonKind { primary, secondary, danger }

/// BFF button. Primary = orange fill, secondary = orange outline,
/// danger = red outline. Pass onPressed: null to show the disabled style.
///
/// It fills the width by default. Inside a Row, wrap it in Expanded.
class BffButton extends StatelessWidget {
  const BffButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = BffButtonKind.primary,
    this.icon,
    this.expand = true,
    this.small = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final BffButtonKind kind;
  final IconData? icon;
  final bool expand;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null;
    Color bg;
    Color fg;
    Color border;
    switch (kind) {
      case BffButtonKind.primary:
        bg = AppColors.primary;
        fg = AppColors.textOnPrimary;
        border = AppColors.primary;
        break;
      case BffButtonKind.secondary:
        bg = AppColors.surface;
        fg = AppColors.primary;
        border = AppColors.primary;
        break;
      case BffButtonKind.danger:
        bg = AppColors.surface;
        fg = AppColors.error;
        border = AppColors.error;
        break;
    }
    if (disabled) {
      bg = AppColors.border;
      fg = AppColors.textMuted;
      border = AppColors.border;
    }

    final content = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 18, color: fg),
          const SizedBox(width: AppSpacing.sm),
        ],
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: AppText.button.copyWith(color: fg, fontSize: small ? 13 : 14),
          ),
        ),
      ],
    );

    final button = Material(
      color: bg,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        side: BorderSide(color: border, width: 1.5),
      ),
      child: InkWell(
        onTap: onPressed,
        // Soft press tint: white on the orange fill, the button colour on outlines.
        splashColor: (kind == BffButtonKind.primary ? Colors.white : fg).withValues(alpha: 0.16),
        highlightColor: (kind == BffButtonKind.primary ? Colors.white : fg).withValues(alpha: 0.08),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: small ? 14 : 16, vertical: small ? 8 : 12),
          child: content,
        ),
      ),
    );

    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}
