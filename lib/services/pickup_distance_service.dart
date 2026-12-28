import 'package:geolocator/geolocator.dart';

import '../models/pickup_point.dart';

class PickupDistance {
  const PickupDistance(this.point, this.meters);

  final PickupPoint point;
  final double meters;

  String get label => '${(meters / 1000).toStringAsFixed(1)} km';
}

/// Straight-line distance in metres, not travel distance or driving time.
List<PickupDistance> rankPickupPoints(
  List<PickupPoint> points, {
  required double latitude,
  required double longitude,
}) {
  final distances = points.map((point) {
    return PickupDistance(
      point,
      Geolocator.distanceBetween(latitude, longitude, point.lat, point.lng),
    );
  }).toList();

  distances.sort((a, b) {
    final byDistance = a.meters.compareTo(b.meters);
    if (byDistance != 0) return byDistance;
    final byName = a.point.name.compareTo(b.point.name);
    return byName != 0 ? byName : a.point.id.compareTo(b.point.id);
  });
  return distances;
}
