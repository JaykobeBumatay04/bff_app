import 'package:flutter/material.dart';

import 'package:bff_app/core/routes.dart';
import 'package:bff_app/core/theme/app_colors.dart';
import 'package:bff_app/core/theme/app_spacing.dart';
import 'package:bff_app/core/theme/app_text.dart';
import 'package:bff_app/views/widgets/empty_state.dart';
import 'package:bff_app/views/widgets/photo_box.dart';
import 'package:bff_app/controllers/map_controller.dart';
import 'package:bff_app/models/nearby_establishment.dart';
import 'package:bff_app/core/utils/distance_formatter.dart';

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
  }) async {
    final selected = await showModalBottomSheet<NearbyEstablishment>(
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

    if (selected == null || !context.mounted) return;
    if (onSelectPlace != null) {
      onSelectPlace(selected);
      return;
    }
    await Navigator.pushNamed(
      context,
      Routes.establishment,
      arguments: selected,
    );
  }

  void _handleItemTap(BuildContext context, NearbyEstablishment place) {
    Navigator.of(context).pop(place);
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
                child: ListView.separated(
                  controller: scrollController,
                  padding: places.isEmpty
                      ? EdgeInsets.zero
                      : const EdgeInsets.symmetric(
                          vertical: AppSpacing.sm,
                        ),
                  itemCount: places.isEmpty ? 1 : places.length,
                  separatorBuilder: (_, _) => places.isEmpty
                      ? const SizedBox.shrink()
                      : const Divider(
                          height: 1,
                          indent: AppSpacing.screenPadding,
                          endIndent: AppSpacing.screenPadding,
                          color: AppColors.border,
                        ),
                  itemBuilder: (context, index) {
                    if (places.isEmpty) {
                      return const EmptyState(
                        icon: Icons.storefront_outlined,
                        title: 'No places within 2 km',
                        message:
                            'No active establishments were found inside your 2 km radius.',
                      );
                    }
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
                            PhotoBox.place(
                              width: 56,
                              height: 56,
                              imageUrl: est.imageUrl,
                              name: est.name,
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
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
