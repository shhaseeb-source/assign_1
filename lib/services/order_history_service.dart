import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/order_record.dart';
import 'shop_service.dart';

class OrderHistory {
  const OrderHistory(this.orders, {required this.fromCache, required this.pending});

  final List<OrderRecord> orders;
  final bool fromCache, pending;
  int get total => orders.length;
  int get pickupCount => orders.where((order) => order.isPickup).length;
  int get deliveryCount => total - pickupCount;
}

class OrderHistoryService {
  OrderHistoryService({FirebaseFirestore? db, FirebaseAuth? auth})
    : _db = db ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  Stream<OrderHistory> watchMine() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return Stream.error(const ShopException('Please log in again.'));

    // This constraint matches the owner-only Firestore list rule.
    // Sort locally to avoid needing a new composite index for the coursework.
    return _db.collection('orders')
        .where('userId', isEqualTo: uid)
        .snapshots(includeMetadataChanges: true)
        .map((snapshot) {
          if (_auth.currentUser?.uid != uid) {
            throw const ShopException('Your session changed. Please log in again.');
          }
          final orders = snapshot.docs
              .map((doc) => OrderRecord.fromMap(doc.id, doc.data())).toList();
          orders.sort((a, b) {
            final aTime = a.createdAt?.millisecondsSinceEpoch ?? 0;
            final bTime = b.createdAt?.millisecondsSinceEpoch ?? 0;
            final byTime = bTime.compareTo(aTime);
            return byTime != 0 ? byTime : a.id.compareTo(b.id);
          });
          return OrderHistory(
            List.unmodifiable(orders),
            fromCache: snapshot.metadata.isFromCache,
            pending: snapshot.metadata.hasPendingWrites,
          );
        });
  }
}
