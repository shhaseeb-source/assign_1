import 'product.dart';

/// The document ID is the product ID: one row per product per user.
class CartItem {
  final String id, title, imageUrl;
  final int price, quantity;
  const CartItem({
    required this.id,
    required this.title,
    required this.imageUrl,
    required this.price,
    required this.quantity,
  });

  factory CartItem.fromMap(String id, Map<String, dynamic> data) {
    final quantity = nonNegativeInt(data, 'quantity');
    if (quantity < 1) {
      throw const FormatException('Cart quantity must be at least 1.');
    }
    return CartItem(
      id: id,
      title: requiredText(data, 'title'),
      imageUrl: requiredText(data, 'imageUrl'),
      price: nonNegativeInt(data, 'price'),
      quantity: quantity,
    );
  }

  int get lineTotal => price * quantity;
  Map<String, dynamic> toOrderMap() => {
    'productId': id,
    'title': title,
    'price': price,
    'quantity': quantity,
  };
}
