import 'package:flutter/material.dart';

import 'package:bff_app/core/routes.dart';
import 'package:bff_app/core/theme/app_colors.dart';
import 'package:bff_app/core/theme/app_spacing.dart';
import 'package:bff_app/core/theme/app_text.dart';
import 'package:bff_app/views/widgets/bff_button.dart';
import 'package:bff_app/views/widgets/bff_toast.dart';
import 'package:bff_app/views/widgets/photo_box.dart';
import 'package:bff_app/models/nearby_establishment.dart';
import 'package:bff_app/views/screens/map/directions_screen.dart';
import 'package:bff_app/core/utils/distance_formatter.dart';

/// BR-04 preview card overlay displayed when an establishment pin is tapped.
class EstablishmentPinPreviewCard extends StatelessWidget {
  const EstablishmentPinPreviewCard({
    super.key,
    required this.item,
    this.onClose,
    this.onViewDetails,
    this.onDirections,
  });

  final NearbyEstablishment item;
  final VoidCallback? onClose;
  final VoidCallback? onViewDetails;
  final VoidCallback? onDirections;

  Future<void> _handleDirections(BuildContext context) async {
    if (onDirections != null) {
      onDirections!();
      return;
    }

    final est = item.establishment;
    final launched = await DirectionsScreen.launchExternalDirections(
      latitude: est.latitude,
      longitude: est.longitude,
    );
    if (!context.mounted) return;
    if (!launched) {
      showBffToast(
        context,
        'Could not launch Google Maps or Waze.',
        icon: Icons.error_outline,
      );
      Navigator.pushNamed(context, Routes.directions, arguments: est);
    }
  }

  void _handleViewDetails(BuildContext context) {
    if (onViewDetails != null) {
      onViewDetails!();
      return;
    }
    Navigator.pushNamed(
      context,
      Routes.establishment,
      arguments: item,
    );
  }

  @override
  Widget build(BuildContext context) {
    final est = item.establishment;
    final distanceLabel = formatDistance(item.distanceMeters);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PhotoBox.place(
                width: 72,
                height: 72,
                imageUrl: est.imageUrl,
                name: est.name,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            est.name,
                            style: AppText.bodyMedium.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (onClose != null)
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: onClose,
                            child: const Padding(
                              padding: EdgeInsets.only(left: AppSpacing.xs),
                              child: Icon(
                                Icons.close,
                                size: 18,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      est.address.isEmpty
                          ? 'Address unavailable'
                          : est.address,
                      style: AppText.caption,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.near_me_outlined,
                          size: 14,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          distanceLabel,
                          style: AppText.caption.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: BffButton(
                  label: 'View details',
                  kind: BffButtonKind.secondary,
                  small: true,
                  onPressed: () => _handleViewDetails(context),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: BffButton(
                  label: 'Directions',
                  kind: BffButtonKind.primary,
                  small: true,
                  icon: Icons.directions_outlined,
                  onPressed: () => _handleDirections(context),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
