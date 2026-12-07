import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:bff_app/core/routes.dart';
import 'package:bff_app/core/theme/app_colors.dart';
import 'package:bff_app/core/theme/app_spacing.dart';
import 'package:bff_app/core/theme/app_text.dart';
import 'package:bff_app/views/widgets/bff_app_bar.dart';
import 'package:bff_app/views/widgets/bff_button.dart';
import 'package:bff_app/views/widgets/bff_card.dart';
import 'package:bff_app/views/widgets/bff_toast.dart';
import 'package:bff_app/views/widgets/empty_state.dart';
import 'package:bff_app/models/place.dart';
import 'package:bff_app/models/search_models.dart';
import 'package:bff_app/models/nearby_establishment.dart';
import 'package:bff_app/models/establishment_location_model.dart';
import 'package:bff_app/services/map_service.dart';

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
class DirectionsScreen extends StatefulWidget {
  const DirectionsScreen({
    super.key,
    this.establishment,
    this.latitude,
    this.longitude,
    this.placeName,
    this.address,
    this.mapService,
  });

  final EstablishmentLocationModel? establishment;
  final double? latitude;
  final double? longitude;
  final String? placeName;
  final String? address;
  final MapService? mapService;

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

  @override
  State<DirectionsScreen> createState() => _DirectionsScreenState();
}

class _DirectionsScreenState extends State<DirectionsScreen> {
  _DirectionsTarget? _target;
  bool _isResolving = false;
  bool _initialized = false;

  MapService get _mapService => widget.mapService ?? MapService.instance;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _resolveInitialTarget();
  }

  void _resolveInitialTarget() {
    final args = ModalRoute.of(context)?.settings.arguments;
    final direct = _resolveDirectTarget(args);
    if (direct != null) {
      _target = direct;
      return;
    }

    final query = _extractLookupQuery(args);
    if (query == null) {
      _target = null;
      return;
    }

    if (widget.mapService == null && !MapService.isConfigured) {
      final fallback = MapService.findFallback(id: query.id, name: query.name);
      if (fallback != null) {
        _target = _buildTargetFromModel(
          fallback,
          preferredName: query.name,
          preferredAddress: query.address,
        );
      }
      return;
    }

    _isResolving = true;
    unawaited(_resolveAsyncTarget(query));
  }

  Future<void> _resolveAsyncTarget(_LookupQuery query) async {
    final resolved = await _mapService.findEstablishment(
      id: query.id,
      name: query.name,
    );
    if (!mounted) return;
    setState(() {
      _isResolving = false;
      _target = resolved == null
          ? null
          : _buildTargetFromModel(
              resolved,
              preferredName: query.name,
              preferredAddress: query.address,
            );
    });
  }

  _DirectionsTarget? _resolveDirectTarget(Object? args) {
    if (widget.establishment != null) {
      return _buildTargetFromModel(widget.establishment!);
    }
    if (widget.latitude != null && widget.longitude != null) {
      return _DirectionsTarget(
        latitude: widget.latitude!,
        longitude: widget.longitude!,
        name: (widget.placeName == null || widget.placeName!.trim().isEmpty)
            ? 'Selected destination'
            : widget.placeName!.trim(),
        address: widget.address?.trim() ?? '',
      );
    }

    if (args is EstablishmentLocationModel) {
      return _buildTargetFromModel(args);
    }
    if (args is NearbyEstablishment) {
      return _buildTargetFromModel(args.establishment);
    }
    if (args is EstablishmentDetail &&
        args.latitude != null &&
        args.longitude != null &&
        args.latitude!.isFinite &&
        args.longitude!.isFinite) {
      return _DirectionsTarget(
        latitude: args.latitude!,
        longitude: args.longitude!,
        name: args.name.trim().isEmpty
            ? 'Selected destination'
            : args.name.trim(),
        address: args.address.trim(),
      );
    }
    if (args is Map) {
      final map = Map<String, dynamic>.from(args);
      final lat = _toDouble(map['lat'] ?? map['latitude']);
      final lng = _toDouble(map['lng'] ?? map['longitude']);
      if (lat != null && lng != null && lat.isFinite && lng.isFinite) {
        final rawName = (map['name'] ?? map['placeName'] ?? map['place_name'])
            ?.toString()
            .trim();
        return _DirectionsTarget(
          latitude: lat,
          longitude: lng,
          name: (rawName == null || rawName.isEmpty)
              ? 'Selected destination'
              : rawName,
          address: map['address']?.toString().trim() ?? '',
        );
      }
    }
    return null;
  }

  _LookupQuery? _extractLookupQuery(Object? args) {
    if (args is EstablishmentDetail) {
      return _LookupQuery(
        id: args.id,
        name: args.name,
        address: args.address,
      );
    }
    if (args is Place) {
      return _LookupQuery(name: args.name);
    }
    if (args is String) {
      final trimmed = args.trim();
      if (trimmed.isNotEmpty) {
        return _LookupQuery(id: trimmed, name: trimmed);
      }
    }
    if (args is Map) {
      final map = Map<String, dynamic>.from(args);
      final id = (map['id'] ?? map['establishmentId'] ?? map['establishment_id'])
          ?.toString()
          .trim();
      final name = (map['name'] ?? map['placeName'] ?? map['place_name'])
          ?.toString()
          .trim();
      final address = map['address']?.toString().trim();
      if ((id != null && id.isNotEmpty) || (name != null && name.isNotEmpty)) {
        return _LookupQuery(id: id, name: name, address: address);
      }
    }
    return null;
  }

  _DirectionsTarget _buildTargetFromModel(
    EstablishmentLocationModel model, {
    String? preferredName,
    String? preferredAddress,
  }) {
    final name = (preferredName != null && preferredName.trim().isNotEmpty)
        ? preferredName.trim()
        : model.name;
    final address =
        (preferredAddress != null && preferredAddress.trim().isNotEmpty)
            ? preferredAddress.trim()
            : model.address;
    return _DirectionsTarget(
      latitude: model.latitude,
      longitude: model.longitude,
      name: name,
      address: address,
    );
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
    final launched = await DirectionsScreen.launchExternalDirections(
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
    final launched = await DirectionsScreen._tryLaunchExternal(
      DirectionsScreen.wazeUri(
        latitude: target.latitude,
        longitude: target.longitude,
      ),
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
    final target = _target;

    return Scaffold(
      backgroundColor: AppColors.screen,
      appBar: BffAppBar(
        title: 'Directions',
        onBack: () => Navigator.canPop(context)
            ? Navigator.pop(context)
            : Navigator.pushReplacementNamed(context, Routes.map),
      ),
      body: _isResolving
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : target == null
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
                      onPressed: () =>
                          _openGoogleMapsWithFallback(context, target),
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

class _LookupQuery {
  const _LookupQuery({
    this.id,
    this.name,
    this.address,
  });

  final String? id;
  final String? name;
  final String? address;
}
