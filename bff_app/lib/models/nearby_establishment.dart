import 'package:latlong2/latlong.dart';

import 'package:bff_app/models/establishment_location_model.dart';

/// Establishment paired with its computed distance from the user.
class NearbyEstablishment {
  const NearbyEstablishment({
    required this.establishment,
    required this.distanceMeters,
    required this.formattedDistance,
  });

  final EstablishmentLocationModel establishment;
  final double distanceMeters;
  final String formattedDistance;

  LatLng get latLng => LatLng(establishment.latitude, establishment.longitude);
}
