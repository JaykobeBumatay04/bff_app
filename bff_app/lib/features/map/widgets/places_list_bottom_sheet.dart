import 'package:flutter/material.dart';

import '../../../core/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/photo_box.dart';
import '../controllers/map_controller.dart';
import '../utils/distance_formatter.dart';

/// BR-05 modal bottom sheet listing nearby places within 2 km, nearest first.
class PlacesListBottomSheet extends StatelessWidget {
  const PlacesListBottomSheet({
    super.key,
    required this.mapController,
    required this.scrollController,
    this.onSelectPlace,
  });

  final MapController mapController;
  final ScrollController scrollController;
  final ValueChanged<NearbyEstablishment>? onSelectPlace;

  /// Presents the swipeable places list modal bottom sheet.
  static Future<void> show(
    BuildContext context, {
    required MapController mapController,
    ValueChanged<NearbyEstablishment>? onSelectPlace,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusSheet),
        ),
      ),
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.55,
          minChildSize: 0.35,
          maxChildSize: 0.9,
          builder: (_, scrollController) {
            return PlacesListBottomSheet(
              mapController: mapController,
              scrollController: scrollController,
              onSelectPlace: onSelectPlace,
            );
          },
        );
      },
    );
  }

  void _handleItemTap(BuildContext context, NearbyEstablishment place) {
    Navigator.pop(context);
    if (onSelectPlace != null) {
      onSelectPlace!(place);
      return;
    }
    Navigator.pushNamed(
      context,
      Routes.establishment,
      arguments: place.establishment.id,
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: ListenableBuilder(
        listenable: mapController,
        builder: (context, _) {
          final places = mapController.nearbyEstablishments;

          return Column(
            children: [
              const SizedBox(height: AppSpacing.md),
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenPadding,
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Nearby places', style: AppText.h3),
                          Text(
                            '${places.length} ${places.length == 1 ? 'place' : 'places'} within 2 km',
                            style: AppText.caption,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.close,
                        size: 20,
                        color: AppColors.textMuted,
                      ),
                      tooltip: 'Close',
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.border),
              Expanded(
                child: places.isEmpty
                    ? ListView(
                        controller: scrollController,
                        children: const [
                          EmptyState(
                            icon: Icons.storefront_outlined,
                            title: 'No places within 2 km',
                            message:
                                'No active establishments were found inside your 2 km radius.',
                          ),
                        ],
                      )
                    : ListView.separated(
                        controller: scrollController,
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.sm,
                        ),
                        itemCount: places.length,
                        separatorBuilder: (_, _) => const Divider(
                          height: 1,
                          indent: AppSpacing.screenPadding,
                          endIndent: AppSpacing.screenPadding,
                          color: AppColors.border,
                        ),
                        itemBuilder: (context, index) {
                          final place = places[index];
                          final est = place.establishment;
                          final distance = formatDistance(place.distanceMeters);

                          return InkWell(
                            onTap: () => _handleItemTap(context, place),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.screenPadding,
                                vertical: AppSpacing.md,
                              ),
                              child: Row(
                                children: [
                                  PhotoBox(
                                    width: 56,
                                    height: 56,
                                    imageUrl: est.imageUrl,
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          est.name,
                                          style: AppText.bodyMedium,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        if (est.address.isNotEmpty) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            est.address,
                                            style: AppText.caption,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Text(
                                    distance,
                                    style: AppText.caption.copyWith(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  const Icon(
                                    Icons.chevron_right,
                                    size: 18,
                                    color: AppColors.textMuted,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
