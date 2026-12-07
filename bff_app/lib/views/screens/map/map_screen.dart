import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart' as fm;
import 'package:latlong2/latlong.dart';

import 'package:bff_app/core/routes.dart';
import 'package:bff_app/core/theme/app_colors.dart';
import 'package:bff_app/core/theme/app_spacing.dart';
import 'package:bff_app/core/theme/app_text.dart';
import 'package:bff_app/views/widgets/bff_bottom_nav.dart';
import 'package:bff_app/views/widgets/bff_button.dart';
import 'package:bff_app/views/widgets/bff_card.dart';
import 'package:bff_app/views/widgets/bff_sheet.dart';
import 'package:bff_app/controllers/location_controller.dart';
import 'package:bff_app/controllers/map_controller.dart';
import 'package:bff_app/services/map_service.dart';
import 'package:bff_app/views/screens/map/widgets/establishment_pin_preview_card.dart';
import 'package:bff_app/views/screens/map/widgets/location_disabled_view.dart';
import 'package:bff_app/views/screens/map/widgets/map_floating_header.dart';
import 'package:bff_app/views/screens/map/widgets/places_list_bottom_sheet.dart';

/// BR-01 to BR-05 & BR-07 main Map tab screen.
class MapScreen extends StatefulWidget {
  const MapScreen({
    super.key,
    this.locationController,
    this.mapController,
  });

  final LocationController? locationController;
  final MapController? mapController;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  static const LatLng _fallbackCenter = LatLng(14.6091, 120.9896);
  static const double _defaultZoom = 15.0;

  late final LocationController _locationController;
  late final MapController _mapController;
  late final bool _ownsMapController;
  final fm.MapController _tileMapController = fm.MapController();

  bool _hasCenteredOnUser = false;
  bool _isSearchSheetOpen = false;

  @override
  void initState() {
    super.initState();
    _ownsMapController = widget.mapController == null;

    // Session-wide, shared with Home: the position found there is reused.
    _locationController = widget.locationController ?? LocationController.instance;
    _mapController = widget.mapController ??
        MapController(
          mapService: MapService.instance,
          locationController: _locationController,
        );

    _locationController.addListener(_handleLocationUpdate);
    unawaited(_bootstrap());
  }

  /// Location and establishments load in parallel; the map re-filters when
  /// a fix arrives. With a session position, initialize returns at once.
  Future<void> _bootstrap() async {
    unawaited(_locationController.initialize());
    await _mapController.loadEstablishments();
  }

  void _handleLocationUpdate() {
    final userLatLng = _locationController.currentLatLng;
    if (userLatLng != null && !_hasCenteredOnUser) {
      _hasCenteredOnUser = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _tileMapController.move(userLatLng, _defaultZoom);
      });
    }
  }

  @override
  void dispose() {
    _locationController.removeListener(_handleLocationUpdate);
    if (_ownsMapController) _mapController.dispose();
    _tileMapController.dispose();
    super.dispose();
  }

  void _onTabTap(BffTab tab) {
    final route = switch (tab) {
      BffTab.home => Routes.home,
      BffTab.map => null,
      BffTab.saved => Routes.saved,
      BffTab.account => Routes.account,
    };
    if (route != null) {
      Navigator.pushReplacementNamed(context, route);
    }
  }

  Future<void> _openSearchSheet() async {
    if (_isSearchSheetOpen) return;
    _isSearchSheetOpen = true;
    try {
      final query = await showBffSheet<String>(
        context,
        title: 'Filter nearby places',
        child: _SearchPlacesSheet(initialQuery: _mapController.searchQuery),
      );
      if (!mounted || query == null) return;
      _mapController.setSearchQuery(query);
    } finally {
      _isSearchSheetOpen = false;
    }
  }

  void _openPlacesList() {
    PlacesListBottomSheet.show(
      context,
      mapController: _mapController,
      onSelectPlace: (place) {
        _mapController.selectEstablishment(place);
        _tileMapController.move(place.latLng, 16.0);
      },
    );
  }

  List<LatLng> _buildRadiusCirclePoints(LatLng center) {
    const distance = Distance(roundResult: false);
    const stepDegrees = 6;
    return [
      for (int bearing = 0; bearing < 360; bearing += stepDegrees)
        distance.offset(
          center,
          MapController.nearbyRadiusMeters,
          bearing.toDouble(),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.screen,
        bottomNavigationBar: BffBottomNav(
          current: BffTab.map,
          onTap: _onTabTap,
        ),
        body: ListenableBuilder(
          listenable: Listenable.merge([_locationController, _mapController]),
          builder: (context, _) {
            if (_locationController.isLoading &&
                !_locationController.isLocationAvailable) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              );
            }

            if (_locationController.isLocationDisabled) {
              return SafeArea(
                child: LocationDisabledView(
                  locationController: _locationController,
                ),
              );
            }

            final userLatLng = _locationController.currentLatLng;
            final center = userLatLng ?? _fallbackCenter;
            final nearby = _mapController.nearbyEstablishments;
            final selected = _mapController.selectedEstablishment;

            return Stack(
              children: [
                fm.FlutterMap(
                  mapController: _tileMapController,
                  options: fm.MapOptions(
                    initialCenter: center,
                    initialZoom: _defaultZoom,
                    onTap: (_, _) => _mapController.clearSelection(),
                  ),
                  children: [
                    fm.TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.bff.app',
                    ),
                    if (userLatLng != null)
                      fm.PolygonLayer(
                        polygons: [
                          fm.Polygon(
                            points: _buildRadiusCirclePoints(userLatLng),
                            color: AppColors.primary.withValues(alpha: 0.06),
                            borderColor: AppColors.primary,
                            borderStrokeWidth: 2,
                            pattern: fm.StrokePattern.dashed(
                              segments: const [8, 6],
                            ),
                          ),
                        ],
                      ),
                    fm.MarkerLayer(
                      markers: [
                        if (userLatLng != null)
                          fm.Marker(
                            point: userLatLng,
                            width: 24,
                            height: 24,
                            child: const _UserLocationMarker(),
                          ),
                        for (final item in nearby)
                          fm.Marker(
                            point: item.latLng,
                            width: 36,
                            height: 36,
                            child: _EstablishmentPin(
                              selected: selected?.establishment.id ==
                                  item.establishment.id,
                              onTap: () =>
                                  _mapController.selectEstablishment(item),
                            ),
                          ),
                      ],
                    ),
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.only(
                          right: AppSpacing.sm,
                          bottom: AppSpacing.xs,
                        ),
                        child: fm.SimpleAttributionLayer.singleLink(
                          text: '© OpenStreetMap contributors',
                          backgroundColor:
                              AppColors.surface.withValues(alpha: 0.85),
                          foregroundColor: AppColors.textMuted,
                          textStyle: AppText.caption.copyWith(fontSize: 11),
                        ),
                      ),
                    ),
                  ],
                ),
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenPadding,
                      AppSpacing.md,
                      AppSpacing.screenPadding,
                      0,
                    ),
                    child: MapFloatingHeader(
                      searchText: _mapController.searchQuery.isEmpty
                          ? 'Search nearby places...'
                          : _mapController.searchQuery,
                      hasActiveQuery: _mapController.searchQuery.isNotEmpty,
                      onSearchTap: _openSearchSheet,
                      onListTap: _openPlacesList,
                    ),
                  ),
                ),
                if (userLatLng != null && selected == null)
                  Positioned(
                    right: AppSpacing.screenPadding,
                    bottom: AppSpacing.xl,
                    child: _RecenterButton(
                      onTap: () =>
                          _tileMapController.move(userLatLng, _defaultZoom),
                    ),
                  ),
                if (_mapController.isLoading && !_mapController.hasLoaded)
                  const Positioned(
                    top: 112,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: BffCard(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.sm,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.primary,
                              ),
                            ),
                            SizedBox(width: AppSpacing.sm),
                            Text('Loading nearby spots...'),
                          ],
                        ),
                      ),
                    ),
                  ),
                if (_mapController.errorMessage != null)
                  Positioned(
                    left: AppSpacing.screenPadding,
                    right: AppSpacing.screenPadding,
                    bottom: AppSpacing.xl,
                    child: _MapErrorCard(
                      message: _mapController.errorMessage!,
                      onRetry: () => _mapController.loadEstablishments(),
                    ),
                  )
                else if (_mapController.isEmptyNearby)
                  Positioned(
                    left: AppSpacing.screenPadding,
                    right: AppSpacing.screenPadding,
                    bottom: AppSpacing.xl,
                    child: _EmptyNearbyOverlay(
                      hasSearchFilter: _mapController.searchQuery.isNotEmpty,
                      onClearFilter: () => _mapController.setSearchQuery(''),
                    ),
                  )
                else if (selected != null)
                  Positioned(
                    left: AppSpacing.screenPadding,
                    right: AppSpacing.screenPadding,
                    bottom: AppSpacing.xl,
                    child: EstablishmentPinPreviewCard(
                      item: selected,
                      onClose: _mapController.clearSelection,
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SearchPlacesSheet extends StatefulWidget {
  const _SearchPlacesSheet({required this.initialQuery});

  final String initialQuery;

  @override
  State<_SearchPlacesSheet> createState() => _SearchPlacesSheetState();
}

class _SearchPlacesSheetState extends State<_SearchPlacesSheet> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  bool _isClosing = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialQuery);
    _focusNode = FocusNode();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_isClosing && _focusNode.canRequestFocus) {
        _focusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _closeWithQuery(String query) {
    if (_isClosing) return;
    _isClosing = true;
    _focusNode.unfocus();
    Navigator.of(context).pop(query);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _controller,
          focusNode: _focusNode,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Search by name or street...',
            prefixIcon: const Icon(Icons.search, color: AppColors.primary),
            filled: true,
            fillColor: AppColors.screen,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              borderSide: const BorderSide(color: AppColors.border),
            ),
          ),
          onSubmitted: _closeWithQuery,
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: BffButton(
                label: 'Clear',
                kind: BffButtonKind.secondary,
                onPressed: () => _closeWithQuery(''),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: BffButton(
                label: 'Apply',
                onPressed: () => _closeWithQuery(_controller.text),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _UserLocationMarker extends StatelessWidget {
  const _UserLocationMarker();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.info,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.surface, width: 3),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
    );
  }
}

class _EstablishmentPin extends StatelessWidget {
  const _EstablishmentPin({
    required this.selected,
    required this.onTap,
  });

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final size = selected ? 32.0 : 26.0;
    return GestureDetector(
      onTap: onTap,
      child: Center(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.surface,
              width: selected ? 3 : 2,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Center(
            child: Container(
              width: selected ? 10 : 8,
              height: selected ? 10 : 8,
              decoration: const BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RecenterButton extends StatelessWidget {
  const _RecenterButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: const CircleBorder(side: BorderSide(color: AppColors.border)),
      elevation: 3,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: const SizedBox(
          width: 44,
          height: 44,
          child: Icon(
            Icons.my_location,
            size: 20,
            color: AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _EmptyNearbyOverlay extends StatelessWidget {
  const _EmptyNearbyOverlay({
    required this.hasSearchFilter,
    required this.onClearFilter,
  });

  final bool hasSearchFilter;
  final VoidCallback onClearFilter;

  @override
  Widget build(BuildContext context) {
    return BffCard(
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.storefront_outlined,
              color: AppColors.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  hasSearchFilter
                      ? 'No matching spots within 2 km'
                      : 'No places within 2 km',
                  style: AppText.bodyMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  hasSearchFilter
                      ? 'Clear your search filter to see all nearby spots.'
                      : 'No active food establishments were found near your current location.',
                  style: AppText.caption,
                ),
              ],
            ),
          ),
          if (hasSearchFilter) ...[
            const SizedBox(width: AppSpacing.sm),
            BffButton(
              label: 'Clear',
              kind: BffButtonKind.secondary,
              small: true,
              expand: false,
              onPressed: onClearFilter,
            ),
          ],
        ],
      ),
    );
  }
}

class _MapErrorCard extends StatelessWidget {
  const _MapErrorCard({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return BffCard(
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.error),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              message,
              style: AppText.body.copyWith(color: AppColors.textPrimary),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          BffButton(
            label: 'Retry',
            small: true,
            expand: false,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}
