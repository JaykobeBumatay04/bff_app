import 'package:flutter/material.dart';

import 'package:bff_app/core/theme/app_colors.dart';
import 'package:bff_app/core/theme/app_spacing.dart';
import 'package:bff_app/core/theme/app_text.dart';

/// Floating map overlay header with a search/filter pill and a places-list trigger.
class MapFloatingHeader extends StatelessWidget {
  const MapFloatingHeader({
    super.key,
    this.searchText = 'Search nearby places...',
    this.hasActiveQuery = false,
    this.onSearchTap,
    this.onListTap,
  });

  final String searchText;
  final bool hasActiveQuery;
  final VoidCallback? onSearchTap;
  final VoidCallback? onListTap;

  static const double _pillHeight = 40;
  static const List<BoxShadow> _floatingShadow = [
    BoxShadow(
      color: Color(0x14000000),
      blurRadius: 10,
      offset: Offset(0, 3),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: _pillHeight,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
              border: Border.all(color: AppColors.border),
              boxShadow: _floatingShadow,
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onSearchTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.location_on,
                        size: 18,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          searchText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body.copyWith(
                            fontSize: 13,
                            color: hasActiveQuery
                                ? AppColors.textPrimary
                                : AppColors.textMuted,
                            fontWeight: hasActiveQuery
                                ? FontWeight.w500
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Semantics(
          button: true,
          label: 'Open nearby places list',
          child: Container(
            height: _pillHeight,
            width: _pillHeight,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
              border: Border.all(color: AppColors.border),
              boxShadow: _floatingShadow,
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onListTap,
                child: const Center(
                  child: Icon(
                    Icons.format_list_bulleted_rounded,
                    size: 20,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
