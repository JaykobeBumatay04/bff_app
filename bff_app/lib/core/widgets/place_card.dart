import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import 'bff_card.dart';
import 'photo_box.dart';
import 'star_rating.dart';

/// Establishment card: photo, name, type and distance, stars, price range.
class PlaceCard extends StatelessWidget {
  const PlaceCard({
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
                Text(name, style: AppText.bodyMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(distance == null ? type : '$type · $distance', style: AppText.caption),
                const SizedBox(height: 4),
                Row(
                  children: [
                    StarRating(rating: rating ?? 0, size: 12),
                    const SizedBox(width: 6),
                    Text(rating == null ? 'No reviews' : rating!.toStringAsFixed(1), style: AppText.caption),
                    const Spacer(),
                    if (priceRange != null)
                      Text(priceRange!, style: AppText.caption.copyWith(color: AppColors.secondary, fontWeight: FontWeight.w600)),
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
