import 'product.dart';

/// A document from pickupPoints/{id}. Coordinates must be Firestore numbers.
class PickupPoint {
  const PickupPoint({
    required this.id,
    required this.name,
    required this.address,
    required this.lat,
    required this.lng,
  });

  final String id, name, address;
  final double lat, lng;

  factory PickupPoint.fromMap(String id, Map<String, dynamic> data) {
    double coordinate(String key, double limit) {
      final value = data[key];
      if (value is! num || !value.isFinite || value.abs() > limit) {
        throw FormatException('Invalid pickup point $key.');
      }
      return value.toDouble();
    }

    return PickupPoint(
      id: id,
      name: requiredText(data, 'name').trim(),
      address: requiredText(data, 'address').trim(),
      lat: coordinate('lat', 90),
      lng: coordinate('lng', 180),
    );
  }
}
