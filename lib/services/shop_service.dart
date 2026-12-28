import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/product.dart';
import '../models/cart_item.dart';
import '../models/cart_totals.dart';
import '../models/pickup_point.dart';
import '../validators.dart';

/// Firebase operations are kept out of widgets so errors can be handled once.
class ShopService {
  ShopService({FirebaseFirestore? db, String Function()? userId})
    : db = db ?? FirebaseFirestore.instance,
      _userId = userId ?? (() => FirebaseAuth.instance.currentUser?.uid ?? '');

  final FirebaseFirestore db;
  final String Function() _userId;

  String get uid {
    final value = _userId();
    if (value.isEmpty) {
      throw const ShopException('Please log in again.');
    }
    return value;
  }

  Future<List<Product>> loadProducts() async {
    // Server-only makes airplane-mode errors visible instead of silently using cache.
    final snap = await db
        .collection('products')
        .get(const GetOptions(source: Source.server));
    final products = snap.docs
        .map((d) => Product.fromMap(d.id, d.data()))
        .toList();
    products.sort((a, b) => a.title.compareTo(b.title));
    return products;
  }

  CollectionReference<Map<String, dynamic>> get cartRef =>
      db.collection('carts').doc(uid).collection('items');

  Future<Product> loadProduct(String productId) async {
    if (productId.isEmpty) {
      throw const ShopException('Product ID is missing.');
    }
    final doc = await db
        .collection('products')
        .doc(productId)
        .get(const GetOptions(source: Source.server));
    if (!doc.exists) {
      throw const ShopException('This product is no longer available.');
    }
    return Product.fromMap(doc.id, doc.data()!);
  }

  Future<void> addToCart(String productId, int quantity) async {
    if (quantity < 1) {
      throw const ShopException('Choose at least one item.');
    }
    final productRef = db.collection('products').doc(productId);
    final itemRef = cartRef.doc(productId);
    // A transaction keeps repeat adds in ONE document and checks the combined
    // quantity against current stock, even when two devices add at once.
    await db.runTransaction((tx) async {
      final productDoc = await tx.get(productRef);
      final itemDoc = await tx.get(itemRef);
      if (!productDoc.exists) {
        throw const ShopException('Product is unavailable.');
      }
      final product = Product.fromMap(productDoc.id, productDoc.data()!);
      final current = itemDoc.exists
          ? nonNegativeInt(itemDoc.data()!, 'quantity')
          : 0;
      if (current + quantity > product.stock) {
        throw ShopException(
          'Only ${product.stock} available; $current already in your cart.',
        );
      }
      tx.set(itemRef, {
        'title': product.title,
        'imageUrl': product.imageUrl,
        'price': product.price,
        'quantity': current + quantity,
      }, SetOptions(merge: true));
    });
  }

  Stream<CartView> watchCart() => cartRef
      .snapshots(includeMetadataChanges: true)
      .map(
        (snap) => CartView(
          snap.docs.map((d) => CartItem.fromMap(d.id, d.data())).toList(),
          fromCache: snap.metadata.isFromCache,
          pending: snap.metadata.hasPendingWrites,
        ),
      );

  Future<void> changeQuantity(String productId, int change) async {
    final itemRef = cartRef.doc(productId);
    final productRef = db.collection('products').doc(productId);
    await db.runTransaction((tx) async {
      final itemDoc = await tx.get(itemRef);
      final productDoc = await tx.get(productRef);
      if (!itemDoc.exists) {
        throw const ShopException('This item has been removed.');
      }
      if (!productDoc.exists) {
        throw const ShopException(
          'Product is unavailable. Remove it from your cart.',
        );
      }
      final item = CartItem.fromMap(itemDoc.id, itemDoc.data()!);
      final product = Product.fromMap(productDoc.id, productDoc.data()!);
      final next = item.quantity + change;
      if (next < 1) {
        throw const ShopException('Use Remove to delete this item.');
      }
      // Decreasing is always allowed, even if the seller has reduced stock.
      if (change > 0 && next > product.stock) {
        throw ShopException('Only ${product.stock} available.');
      }
      tx.update(itemRef, {'quantity': next, 'price': product.price});
    });
  }

  Future<void> removeItem(String productId) => cartRef.doc(productId).delete();

  /// Read current server values again before ordering; never trust an old summary.
  Future<CheckoutData> loadCheckout() async {
    final snapshot = await cartRef.get(const GetOptions(source: Source.server));
    final items = snapshot.docs
        .map((d) => CartItem.fromMap(d.id, d.data()))
        .toList();
    return CheckoutData(snapshot.docs, items);
  }

  String newOrderId() => db.collection('orders').doc().id;

  Future<String> placeOrder({
    required String orderId,
    required Map<String, String> address,
    PickupPoint? pickupPoint,
  }) async {
    final owner = uid;
    // Reusing this screen's order ID makes a retry after a lost response safe.
    // The userId filter lets the owner-only rules authorize this query.
    final previous = await db
        .collection('orders')
        .where('userId', isEqualTo: owner)
        .where(FieldPath.documentId, isEqualTo: orderId)
        .limit(1)
        .get(const GetOptions(source: Source.server));
    if (previous.docs.isNotEmpty) {
      return orderId;
    }

    final name = address['name']?.trim() ?? '';
    final phone = address['phone']?.trim() ?? '';
    if (name.isEmpty || Validators.phone(phone) != null) {
      throw const ShopException('Enter a valid name and phone number.');
    }
    if (pickupPoint == null &&
        ((address['city'] ?? '').trim().isEmpty ||
         (address['street'] ?? '').trim().isEmpty)) {
      throw const ShopException('Enter your city and street address.');
    }

    // Re-read the selected pickup point from the server. Never save a point
    // that was removed or changed after the customer selected it.
    PickupPoint? verifiedPoint;
    if (pickupPoint != null) {
      final selectedDoc = await db.collection('pickupPoints')
          .doc(pickupPoint.id)
          .get(const GetOptions(source: Source.server));
      if (!selectedDoc.exists) {
        throw const ShopException('This pickup point is unavailable. Choose another.');
      }
      verifiedPoint = PickupPoint.fromMap(selectedDoc.id, selectedDoc.data()!);
      if (verifiedPoint.name != pickupPoint.name ||
          verifiedPoint.address != pickupPoint.address ||
          verifiedPoint.lat != pickupPoint.lat ||
          verifiedPoint.lng != pickupPoint.lng) {
        throw const ShopException('This pickup point changed. Choose it again.');
      }
    }

    final checkout = await loadCheckout();
    if (checkout.items.isEmpty) {
      throw const ShopException('Your cart is empty.');
    }
    if (checkout.items.length > 400) {
      throw const ShopException(
        'Please order fewer than 401 different products at once.',
      );
    }
    // The manual does not deduct stock. Here we still check current stock and
    // price so a removed or changed product cannot silently become an order.
    final products = await Future.wait(
      checkout.items.map((item) => loadProduct(item.id)),
    );
    for (var i = 0; i < products.length; i++) {
      final product = products[i];
      final item = checkout.items[i];
      if (item.quantity > product.stock) {
        throw ShopException(
          'Only ${product.stock} of ${product.title} available. Update your cart.',
        );
      }
      if (item.price != product.price) {
        throw ShopException(
          'The price of ${product.title} changed. Remove it and add it again.',
        );
      }
    }
    if (uid != owner) {
      throw const ShopException('Your session changed. Please log in again.');
    }
    final totals = CartTotals(checkout.items, storePickup: verifiedPoint != null);
    final orderRef = db.collection('orders').doc(orderId);
    final batch = db.batch();
    batch.set(orderRef, {
      'userId': owner,
      'items': checkout.items.map((item) => item.toOrderMap()).toList(),
      'subtotal': totals.subtotal,
      'deliveryFee': totals.deliveryFee,
      'total': totals.total,
      ...orderDeliveryFields(address: address, pickupPoint: verifiedPoint),
      'paymentMethod': 'COD',
      'status': 'placed',
      'createdAt': FieldValue.serverTimestamp(),
    });
    // Order and deletions either ALL commit or NONE commit.
    for (final doc in checkout.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
    return orderRef.id;
  }

  /// Kept separate so the two Firestore payload shapes can be unit-tested.
  static Map<String, dynamic> orderDeliveryFields({
    required Map<String, String> address,
    PickupPoint? pickupPoint,
  }) {
    if (pickupPoint == null) {
      return {'deliveryType': 'home', 'address': address};
    }
    return {
      'deliveryType': 'pickup',
      'pickupPoint': {
        'id': pickupPoint.id,
        'name': pickupPoint.name,
        'address': pickupPoint.address,
        'location': GeoPoint(pickupPoint.lat, pickupPoint.lng),
        'customerName': address['name'],
        'customerPhone': address['phone'],
      },
    };
  }

  static String message(Object error) {
    if (error is ShopException) {
      return error.message;
    }
    if (error is FormatException) {
      return 'Product, cart or pickup point data is invalid. Check Firestore field names and number types.';
    }
    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'Permission denied. Log in and check the Firestore rules.';
        case 'unauthenticated':
          return 'Please log in again.';
        case 'unavailable':
        case 'deadline-exceeded':
          return 'Could not connect. Check your internet and try again.';
      }
    }
    return 'Something went wrong. Please try again.';
  }
}

class ShopException implements Exception {
  const ShopException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Cache data stays readable offline; checkout waits for confirmed server data.
class CartView {
  const CartView(this.items, {this.fromCache = false, this.pending = false});
  final List<CartItem> items;
  final bool fromCache, pending;
}

class CheckoutData {
  const CheckoutData(this.docs, this.items);
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> docs;
  final List<CartItem> items;
}
