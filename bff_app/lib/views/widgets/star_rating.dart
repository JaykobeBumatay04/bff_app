import 'package:flutter/material.dart';

import 'package:bff_app/core/theme/app_colors.dart';

/// Five stars. Pass onChanged to make it tappable (review form).
class StarRating extends StatelessWidget {
  const StarRating({super.key, required this.rating, this.size = 14, this.spacing = 2, this.onChanged});

  final double rating;
  final double size;
  final double spacing;
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) {
    final filled = rating.round();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Padding(
            padding: EdgeInsets.only(right: i < 5 ? spacing : 0),
            child: onChanged == null
                ? Icon(i <= filled ? Icons.star_rounded : Icons.star_outline_rounded, size: size, color: AppColors.star)
                : GestureDetector(
                    onTap: () => onChanged!(i),
                    child: Semantics(
                      button: true,
                      label: '$i star${i > 1 ? 's' : ''}',
                      child: Icon(i <= filled ? Icons.star_rounded : Icons.star_outline_rounded, size: size, color: AppColors.star),
                    ),
                  ),
          ),
      ],
    );
  }
}
