/// Formats a distance in [meters] for UI display.
///
/// Returns `'X m'` below 1000 m and `'Y.Z km'` or `'Y km'` at 1000 m and above
/// (for example `'350 m'`, `'1 km'`, `'1.2 km'`).
String formatDistance(double meters) {
  if (!meters.isFinite || meters <= 0) {
    return '0 m';
  }

  final roundedMeters = meters.round();
  if (roundedMeters < 1000) {
    return '$roundedMeters m';
  }

  final roundedTenthsKm = (meters / 100).round();
  if (roundedTenthsKm % 10 == 0) {
    return '${roundedTenthsKm ~/ 10} km';
  }

  final km = roundedTenthsKm / 10;
  return '${km.toStringAsFixed(1)} km';
}

