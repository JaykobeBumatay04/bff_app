import 'package:flutter/material.dart';

import 'package:bff_app/core/theme/app_colors.dart';
import 'package:bff_app/core/theme/app_spacing.dart';
import 'package:bff_app/core/theme/app_text.dart';
import 'package:bff_app/views/widgets/bff_card.dart';
import 'package:bff_app/views/widgets/photo_box.dart';

/// Meal result card: photo, meal name, place, price (green), rating and distance.
class MealCard extends StatelessWidget {
  const MealCard({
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
                Text(mealName, style: AppText.bodyMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(placeName, style: AppText.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text('₱${formatPrice(price)}', style: AppText.price),
                    const Spacer(),
                    const Icon(Icons.star_rounded, size: 14, color: AppColors.star),
                    const SizedBox(width: 2),
                    Text(rating == null ? 'New' : rating!.toStringAsFixed(1), style: AppText.caption.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w500)),
                    if (distance != null) Text(' · $distance', style: AppText.caption),
                  ],
                ),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: AppSpacing.sm), trailing!],
        ],
      ),
    );
  }
}

/// 65 -> "65", 65.5 -> "65.50"
String formatPrice(num price) => price % 1 == 0 ? price.toInt().toString() : price.toStringAsFixed(2);
