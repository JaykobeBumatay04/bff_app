import 'package:flutter/material.dart';

import 'package:bff_app/core/theme/app_colors.dart';
import 'package:bff_app/core/theme/app_spacing.dart';
import 'package:bff_app/core/theme/app_text.dart';
import 'package:bff_app/views/widgets/bff_button.dart';
import 'package:bff_app/views/widgets/bff_card.dart';
import 'package:bff_app/controllers/location_controller.dart';
import 'package:bff_app/services/location_service.dart';

/// Card view shown when device GPS is off or location permission is denied.
class LocationDisabledView extends StatelessWidget {
  const LocationDisabledView({
    super.key,
    required this.locationController,
    this.padding = const EdgeInsets.all(AppSpacing.screenPadding),
  });

  final LocationController locationController;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: locationController,
      builder: (context, _) {
        final gpsOff = !locationController.isServiceEnabled;
        final deniedForever = locationController.permissionStatus ==
            LocationPermissionStatus.deniedForever;

        final title = gpsOff
            ? 'Turn on device location'
            : 'Location access is required';

        final message = gpsOff
            ? 'Your GPS is turned off. Enable location services so we can show affordable spots within 2 km of you.'
            : deniedForever
                ? 'Location permission is permanently denied. Open Settings to allow BFF to find nearby karinderyas and calculate distances.'
                : 'Allow location access so BFF can center the map on you and list nearby spots within 2 km.';

        return Center(
          child: SingleChildScrollView(
            padding: padding,
            child: BffCard(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: const BoxDecoration(
                      color: AppColors.primaryLight,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      gpsOff
                          ? Icons.location_disabled_outlined
                          : Icons.location_off_outlined,
                      size: 38,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    title,
                    style: AppText.h3,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    message,
                    style: AppText.body.copyWith(color: AppColors.textMuted),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  BffButton(
                    label: 'Open Settings',
                    icon: Icons.settings_outlined,
                    onPressed: () => locationController.openLocationSettings(),
                  ),
                  if (!gpsOff && !deniedForever) ...[
                    const SizedBox(height: AppSpacing.sm),
                    BffButton(
                      label: 'Allow Location',
                      kind: BffButtonKind.secondary,
                      icon: Icons.my_location_outlined,
                      onPressed: () => locationController.requestPermission(),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
