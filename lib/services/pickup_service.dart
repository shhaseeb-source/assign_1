import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/pickup_point.dart';

class PickupService {
  PickupService({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Future<List<PickupPoint>> loadPoints() async {
    final snapshot = await _db
        .collection('pickupPoints')
        .get(const GetOptions(source: Source.server));
    final points = snapshot.docs
        .map((doc) => PickupPoint.fromMap(doc.id, doc.data()))
        .toList();
    points.sort((a, b) => a.name.compareTo(b.name));
    return points;
  }
}
