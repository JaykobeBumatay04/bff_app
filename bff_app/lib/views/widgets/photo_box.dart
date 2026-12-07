import 'package:flutter/material.dart';

import 'package:bff_app/core/theme/app_colors.dart';
import 'package:bff_app/core/theme/app_spacing.dart';
import 'package:bff_app/core/theme/app_text.dart';

/// Food icon for a meal category, used when a meal has no photo.
IconData mealCategoryIcon(String? category) {
  switch (category?.trim().toLowerCase()) {
    case 'rice meals':
      return Icons.rice_bowl_outlined;
    case 'ulam':
      return Icons.dinner_dining_outlined;
    case 'silog':
      return Icons.egg_outlined;
    case 'merienda':
      return Icons.bakery_dining_outlined;
    case 'drinks':
      return Icons.local_cafe_outlined;
    default:
      return Icons.restaurant;
  }
}

/// Initials for an establishment without a photo: first letters of the first
/// two words, uppercase ("Green Place Diner" -> "GP", "Jollibee" -> "J").
String placeInitials(String name) {
  final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).take(2);
  return words.map((w) => String.fromCharCode(w.runes.first)).join().toUpperCase();
}

/// Shows a photo from a URL, or the light-orange placeholder from the mockups.
///
/// When [fallbackIcon] is set, the placeholder shows that icon (orange, no
/// label) instead of the generic "Photo" camera placeholder. When
/// [fallbackInitials] is set, it shows those initials instead.
class PhotoBox extends StatelessWidget {
  const PhotoBox({
    super.key,
    required this.width,
    required this.height,
    this.imageUrl,
    this.label = 'Photo',
    this.radius = AppSpacing.radiusSm,
    this.fallbackIcon,
    this.fallbackInitials,
    this.coverStyle = false,
  });

  /// Establishment thumbnail: falls back to the name's initials in bold orange.
  PhotoBox.place({
    Key? key,
    required double width,
    required double height,
    String? imageUrl,
    required String name,
    double radius = AppSpacing.radiusSm,
  }) : this(
          key: key,
          width: width,
          height: height,
          imageUrl: imageUrl,
          radius: radius,
          fallbackInitials: placeInitials(name),
        );

  /// Establishment cover: falls back to a soft orange gradient banner with
  /// the name's initials big and bold in white.
  PhotoBox.cover({
    Key? key,
    required double width,
    required double height,
    String? imageUrl,
    required String name,
    double radius = AppSpacing.radiusMd,
  }) : this(
          key: key,
          width: width,
          height: height,
          imageUrl: imageUrl,
          radius: radius,
          fallbackInitials: placeInitials(name),
          coverStyle: true,
        );

  /// Meal photo: falls back to the meal category's food icon.
  PhotoBox.meal({
    Key? key,
    required double width,
    required double height,
    String? imageUrl,
    String? category,
    double radius = AppSpacing.radiusSm,
  }) : this(
          key: key,
          width: width,
          height: height,
          imageUrl: imageUrl,
          radius: radius,
          fallbackIcon: mealCategoryIcon(category),
        );

  final double width;
  final double height;
  final String? imageUrl;
  final String label;
  final double radius;
  final IconData? fallbackIcon;
  final String? fallbackInitials;
  final bool coverStyle;

  Widget _buildPlaceholder() {
    if (coverStyle) {
      return Container(
        width: width,
        height: height,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFB27A), Color(0xFFF07C3A)],
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          fallbackInitials ?? '',
          style: AppText.h1.copyWith(
            fontSize: (height * 0.36).clamp(28, 64).toDouble(),
            fontWeight: FontWeight.w800,
            color: Colors.white,
            letterSpacing: 2,
            height: 1,
          ),
        ),
      );
    }
    if (fallbackInitials != null) {
      return Container(
        width: width,
        height: height,
        color: AppColors.primaryLight,
        alignment: Alignment.center,
        child: Text(
          fallbackInitials!,
          style: AppText.h2.copyWith(
            fontSize: (height * 0.32).clamp(14, 32).toDouble(),
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
            height: 1,
          ),
        ),
      );
    }
    return Container(
      width: width,
      height: height,
      color: AppColors.primaryLight,
      child: fallbackIcon != null
          ? Center(
              child: Icon(fallbackIcon, size: (height * 0.45).clamp(18, 40).toDouble(), color: AppColors.primary),
            )
          : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.photo_camera_outlined, size: height > 60 ? 20 : 16, color: const Color(0xFFF0A27A)),
                if (label.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(label, style: AppText.caption.copyWith(fontSize: 10, color: const Color(0xFFC2703D))),
                ],
              ],
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final placeholder = _buildPlaceholder();
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: imageUrl == null || imageUrl!.isEmpty
          ? placeholder
          : Image.network(imageUrl!, width: width, height: height, fit: BoxFit.cover, errorBuilder: (_, _, _) => placeholder),
    );
  }
}
