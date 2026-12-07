import 'package:flutter/material.dart';

import 'package:bff_app/core/theme/app_colors.dart';
import 'package:bff_app/core/theme/app_spacing.dart';
import 'package:bff_app/core/theme/app_text.dart';
import 'package:bff_app/views/widgets/widgets.dart';

/// Local look for Rjon's screens (RJ-01 to RJ-12). These restyle shared
/// widgets for the Search feature only; core/widgets is left as is.

/// Muted line under the app bar, e.g. "8 meals found · nearest first".
TextStyle get rjMetaStyle => AppText.body.copyWith(fontSize: 14, color: AppColors.textMuted);

/// Pill chip at the mockup size (36 tall, 14 px text).
/// selected: light orange fill + orange outline and text.
/// dark: dark outline and text (the Filters button on RJ-05).
class RjChip extends StatelessWidget {
  const RjChip({
    super.key,
    required this.label,
    this.selected = false,
    this.dark = false,
    this.icon,
    this.onTap,
  });

  final String label;
  final bool selected;
  final bool dark;
  final IconData? icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Color fg;
    final Color bg;
    final Color border;
    if (selected) {
      fg = AppColors.primary;
      bg = AppColors.primaryLight;
      border = AppColors.primary;
    } else if (dark) {
      fg = AppColors.textPrimary;
      bg = AppColors.surface;
      border = AppColors.textPrimary;
    } else {
      fg = AppColors.textPrimary;
      bg = AppColors.surface;
      border = AppColors.border;
    }
    return Material(
      color: bg,
      shape: StadiumBorder(side: BorderSide(color: border, width: selected || dark ? 1.2 : 1)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: fg),
                const SizedBox(width: 6),
              ],
              Text(label, style: AppText.body.copyWith(fontSize: 14, color: fg, fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Meal card from RJ-05 / RJ-07 / RJ-11.
class RjMealCard extends StatelessWidget {
  const RjMealCard({
    super.key,
    required this.mealName,
    required this.placeName,
    required this.price,
    this.rating,
    this.distance,
    this.imageUrl,
    this.category,
    this.onTap,
    this.trailing,
  });

  final String mealName;
  final String placeName;
  final num price;
  final double? rating;
  final String? distance;
  final String? imageUrl;
  final String? category;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return BffCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          PhotoBox.meal(width: 72, height: 72, imageUrl: imageUrl, category: category),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  mealName,
                  style: AppText.bodyMedium.copyWith(fontSize: 15, height: 1.35),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  placeName,
                  style: AppText.body.copyWith(fontSize: 13, color: AppColors.textMuted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                _PriceLine(
                  price: Text(
                    '₱${formatPrice(price)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.price.copyWith(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  rating: rating,
                  distance: distance,
                ),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: AppSpacing.xs), trailing!],
        ],
      ),
    );
  }
}

/// Place card in the same style as [RjMealCard] (Results "Places", Saved > Places).
class RjPlaceCard extends StatelessWidget {
  const RjPlaceCard({
    super.key,
    required this.name,
    required this.type,
    this.distance,
    this.rating,
    this.priceRange,
    this.imageUrl,
    this.onTap,
    this.trailing,
  });

  final String name;
  final String type;
  final String? distance;
  final double? rating;
  final String? priceRange;
  final String? imageUrl;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return BffCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          PhotoBox.place(width: 72, height: 72, imageUrl: imageUrl, name: name),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: AppText.bodyMedium.copyWith(fontSize: 15, height: 1.35),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  type,
                  style: AppText.body.copyWith(fontSize: 13, color: AppColors.textMuted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                _PriceLine(
                  price: Text(
                    priceRange ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.price.copyWith(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  rating: rating,
                  distance: distance,
                ),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: AppSpacing.xs), trailing!],
        ],
      ),
    );
  }
}

/// Bottom line of a card: price on the left, "★ rating · distance" pinned to
/// the right edge, both sitting on the same text baseline.
class _PriceLine extends StatelessWidget {
  const _PriceLine({required this.price, this.rating, this.distance});

  final Widget price;
  final double? rating;
  final String? distance;

  @override
  Widget build(BuildContext context) {
    final ratingStyle = AppText.body.copyWith(fontSize: 14, fontWeight: FontWeight.w500);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(child: price),
        const SizedBox(width: AppSpacing.sm),
        Text.rich(
          TextSpan(
            children: [
              const WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Padding(
                  padding: EdgeInsets.only(right: 4),
                  child: Icon(Icons.star_rounded, size: 16, color: AppColors.star),
                ),
              ),
              TextSpan(text: rating == null ? 'New' : rating!.toStringAsFixed(1), style: ratingStyle),
              if (distance != null) TextSpan(text: ' · $distance', style: rjMetaStyle),
            ],
          ),
          maxLines: 1,
          textAlign: TextAlign.right,
        ),
      ],
    );
  }
}

/// Muted trash button used on saved cards (RJ-11).
class RjTrashButton extends StatelessWidget {
  const RjTrashButton({super.key, required this.tooltip, required this.onPressed});

  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.delete_outline, color: AppColors.textMuted, size: 24),
      tooltip: tooltip,
      onPressed: onPressed,
    );
  }
}

/// Empty state from RJ-08 / RJ-12: orange circle icon, bold title, message
/// and a compact button. Sits near the top of the screen, not centered.
class RjEmptyState extends StatelessWidget {
  const RjEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.buttonLabel,
    this.onButton,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? buttonLabel;
  final VoidCallback? onButton;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 56, AppSpacing.xl, AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: const BoxDecoration(color: AppColors.primaryLight, shape: BoxShape.circle),
            child: Icon(icon, size: 36, color: AppColors.primary),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(title, style: AppText.h3.copyWith(fontWeight: FontWeight.w700), textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.sm),
          Text(
            message,
            style: AppText.body.copyWith(fontSize: 15, color: AppColors.textMuted),
            textAlign: TextAlign.center,
          ),
          if (buttonLabel != null) ...[
            const SizedBox(height: AppSpacing.lg),
            BffButton(label: buttonLabel!, onPressed: onButton, expand: false),
          ],
        ],
      ),
    );
  }
}

/// Round bell with the unread dot (same look as Home's header).
class RjBellButton extends StatelessWidget {
  const RjBellButton({super.key, required this.hasUnread, required this.onTap});

  final bool hasUnread;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: hasUnread ? 'Notifications, unread' : 'Notifications',
      child: Material(
        color: AppColors.surface,
        shape: const CircleBorder(side: BorderSide(color: AppColors.border)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Icon(Icons.notifications_none_outlined, size: 22, color: AppColors.textPrimary),
                if (hasUnread)
                  Positioned(
                    top: 9,
                    right: 10,
                    child: Container(
                      width: 9,
                      height: 9,
                      decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
