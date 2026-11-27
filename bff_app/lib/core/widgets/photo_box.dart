import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';

/// Shows a photo from a URL, or the light-orange placeholder from the mockups.
class PhotoBox extends StatelessWidget {
  const PhotoBox({super.key, required this.width, required this.height, this.imageUrl, this.label = 'Photo', this.radius = AppSpacing.radiusSm});

  final double width;
  final double height;
  final String? imageUrl;
  final String label;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: width,
      height: height,
      color: AppColors.primaryLight,
      child: Column(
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
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: imageUrl == null || imageUrl!.isEmpty
          ? placeholder
          : Image.network(imageUrl!, width: width, height: height, fit: BoxFit.cover, errorBuilder: (_, _, _) => placeholder),
    );
  }
}
