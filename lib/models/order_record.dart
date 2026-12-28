import 'package:cloud_firestore/cloud_firestore.dart';

/// A read-only snapshot of the order as it was placed.
class OrderLine {
  const OrderLine({required this.title, required this.quantity, this.price});

  final String title;
  final int quantity;
  final int? price;

  factory OrderLine.fromMap(Map<String, dynamic> data) => OrderLine(
    title: _string(data['title'], fallback: 'Product'),
    quantity: _wholeNumber(data['quantity']) ?? 0,
    price: _wholeNumber(data['price']),
  );
}

class OrderRecord {
  const OrderRecord({
    required this.id,
    required this.status,
    required this.isPickup,
    required this.lines,
    required this.destination,
    required this.paymentMethod,
    this.createdAt,
    this.subtotal,
    this.deliveryFee,
    this.total,
  });

  // Used as an internal widget key, not displayed to the customer.
  final String id;
  final String status, destination, paymentMethod;
  final bool isPickup;
  final List<OrderLine> lines;
  final DateTime? createdAt;
  final int? subtotal, deliveryFee, total;

  int get itemCount => lines.fold(0, (sum, line) => sum + line.quantity);

  factory OrderRecord.fromMap(String id, Map<String, dynamic> data) {
    final isPickup = data['deliveryType'] == 'pickup' ||
        (data['deliveryType'] == null && data['pickupPoint'] is Map);
    final destination = _map(data[isPickup ? 'pickupPoint' : 'address']);
    final rawLines = data['items'];
    final timestamp = data['createdAt'];
    return OrderRecord(
      id: id,
      status: _string(data['status'], fallback: 'unknown'),
      isPickup: isPickup,
      lines: List.unmodifiable(
        rawLines is List
            ? rawLines.whereType<Map>().map((line) => OrderLine.fromMap(_map(line)))
            : const <OrderLine>[],
      ),
      destination: (isPickup
          ? [_string(destination['name']), _string(destination['address'])]
          : [_string(destination['street']), _string(destination['city'])])
          .where((part) => part.isNotEmpty).join(', '),
      paymentMethod: _string(data['paymentMethod']),
      createdAt: timestamp is Timestamp
          ? timestamp.toDate() : (timestamp is DateTime ? timestamp : null),
      subtotal: _wholeNumber(data['subtotal']),
      deliveryFee: _wholeNumber(data['deliveryFee']),
      total: _wholeNumber(data['total']),
    );
  }
}

Map<String, dynamic> _map(Object? value) =>
    value is Map<String, dynamic> ? value
      : value is Map ? Map<String, dynamic>.fromEntries(
          value.entries.where((entry) => entry.key is String).map(
            (entry) => MapEntry(entry.key as String, entry.value),
          ),
        ) : const {};

String _string(Object? value, {String fallback = ''}) =>
    value is String && value.trim().isNotEmpty ? value.trim() : fallback;

int? _wholeNumber(Object? value) =>
    value is num && value.isFinite && value >= 0 && value == value.round()
        ? value.toInt() : null;
