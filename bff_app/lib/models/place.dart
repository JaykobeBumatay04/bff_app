/// A food place shown in lists such as Home's "Nearby places".
class Place {
  const Place({
    required this.name,
    required this.type,
    required this.distance,
    required this.rating,
    required this.priceRange,
    this.imageUrl,
  });

  final String name;
  final String type;
  final String distance;
  final double rating;
  final String priceRange;
  final String? imageUrl;
}
