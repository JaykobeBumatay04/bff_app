import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/bff_app_bar.dart';
import '../../../core/widgets/bff_button.dart';
import '../../../core/widgets/bff_card.dart';
import '../../../core/widgets/bff_toast.dart';
import '../../../core/widgets/empty_state.dart';
import '../controllers/map_controller.dart';
import '../models/establishment_location_model.dart';

/// Destination details resolved for [DirectionsScreen].
class _DirectionsTarget {
  const _DirectionsTarget({
    required this.latitude,
    required this.longitude,
    this.name = 'Selected destination',
    this.address = '',
  });

  final double latitude;
  final double longitude;
  final String name;
  final String address;
}

/// BR-06 Directions screen dispatching external turn-by-turn navigation.
class DirectionsScreen extends StatelessWidget {
  const DirectionsScreen({
    super.key,
    this.establishment,
    this.latitude,
    this.longitude,
    this.placeName,
    this.address,
  });

  final EstablishmentLocationModel? establishment;
  final double? latitude;
  final double? longitude;
  final String? placeName;
  final String? address;

  /// Builds the Google Maps directions URI for [latitude] and [longitude].
  static Uri googleMapsUri({
    required double latitude,
    required double longitude,
  }) {
    return Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$latitude,$longitude',
    );
  }

  /// Builds the Waze fallback URI for [latitude] and [longitude].
  static Uri wazeUri({
    required double latitude,
    required double longitude,
  }) {
    return Uri.parse(
      'https://waze.com/ul?ll=$latitude,$longitude&navigate=yes',
    );
  }

  /// Launches Google Maps directions externally, falling back to Waze.
  static Future<bool> launchExternalDirections({
    required double latitude,
    required double longitude,
  }) async {
    final googleUri = googleMapsUri(latitude: latitude, longitude: longitude);
    if (await _tryLaunchExternal(googleUri)) {
      return true;
    }
    final wazeFallbackUri = wazeUri(latitude: latitude, longitude: longitude);
    return _tryLaunchExternal(wazeFallbackUri);
  }

  static Future<bool> _tryLaunchExternal(Uri uri) async {
    try {
      if (!await canLaunchUrl(uri)) return false;
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  _DirectionsTarget? _resolveTarget(BuildContext context) {
    if (establishment != null) {
      return _DirectionsTarget(
        latitude: establishment!.latitude,
        longitude: establishment!.longitude,
        name: establishment!.name,
        address: establishment!.address,
      );
    }
    if (latitude != null && longitude != null) {
      return _DirectionsTarget(
        latitude: latitude!,
        longitude: longitude!,
        name: (placeName == null || placeName!.trim().isEmpty)
            ? 'Selected destination'
            : placeName!.trim(),
        address: address?.trim() ?? '',
      );
    }

    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is EstablishmentLocationModel) {
      return _DirectionsTarget(
        latitude: args.latitude,
        longitude: args.longitude,
        name: args.name,
        address: args.address,
      );
    }
    if (args is NearbyEstablishment) {
      final est = args.establishment;
      return _DirectionsTarget(
        latitude: est.latitude,
        longitude: est.longitude,
        name: est.name,
        address: est.address,
      );
    }
    if (args is Map<String, dynamic>) {
      final lat = _toDouble(args['lat'] ?? args['latitude']);
      final lng = _toDouble(args['lng'] ?? args['longitude']);
      if (lat != null && lng != null) {
        final rawName = args['name']?.toString().trim();
        return _DirectionsTarget(
          latitude: lat,
          longitude: lng,
          name: (rawName == null || rawName.isEmpty)
              ? 'Selected destination'
              : rawName,
          address: args['address']?.toString().trim() ?? '',
        );
      }
    }
    return null;
  }

  static double? _toDouble(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim());
    return null;
  }

  Future<void> _openGoogleMapsWithFallback(
    BuildContext context,
    _DirectionsTarget target,
  ) async {
    final launched = await launchExternalDirections(
      latitude: target.latitude,
      longitude: target.longitude,
    );
    if (!context.mounted) return;
    if (!launched) {
      showBffToast(
        context,
        'Could not open Google Maps or Waze on this device.',
        icon: Icons.error_outline,
      );
    }
  }

  Future<void> _openWaze(
    BuildContext context,
    _DirectionsTarget target,
  ) async {
    final launched = await _tryLaunchExternal(
      wazeUri(latitude: target.latitude, longitude: target.longitude),
    );
    if (!context.mounted) return;
    if (!launched) {
      showBffToast(
        context,
        'Could not open Waze on this device.',
        icon: Icons.error_outline,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final target = _resolveTarget(context);

    return Scaffold(
      backgroundColor: AppColors.screen,
      appBar: BffAppBar(
        title: 'Directions',
        onBack: () => Navigator.canPop(context)
            ? Navigator.pop(context)
            : Navigator.pushReplacementNamed(context, Routes.map),
      ),
      body: target == null
          ? Center(
              child: EmptyState(
                icon: Icons.directions_off_outlined,
                title: 'No destination selected',
                message:
                    'Pick an establishment from the map first to launch turn-by-turn directions.',
                buttonLabel: 'Back to Map',
                onButton: () => Navigator.canPop(context)
                    ? Navigator.pop(context)
                    : Navigator.pushReplacementNamed(context, Routes.map),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.screenPadding),
              children: [
                BffCard(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: const BoxDecoration(
                          color: AppColors.primaryLight,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.location_on,
                          color: AppColors.primary,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(target.name, style: AppText.h3),
                            if (target.address.isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                target.address,
                                style: AppText.body.copyWith(
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              '${target.latitude.toStringAsFixed(5)}, '
                              '${target.longitude.toStringAsFixed(5)}',
                              style: AppText.caption,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Choose a navigation app',
                  style: AppText.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                BffButton(
                  label: 'Open in Google Maps',
                  icon: Icons.directions_outlined,
                  onPressed: () => _openGoogleMapsWithFallback(context, target),
                ),
                const SizedBox(height: AppSpacing.sm),
                BffButton(
                  label: 'Open in Waze',
                  kind: BffButtonKind.secondary,
                  icon: Icons.navigation_outlined,
                  onPressed: () => _openWaze(context, target),
                ),
              ],
            ),
    );
  }
}
