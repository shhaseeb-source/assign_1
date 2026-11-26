import 'cart_item.dart';

class CartTotals {
  CartTotals(List<CartItem> items)
    : subtotal = items.fold(0, (sum, item) => sum + item.lineTotal),
      itemCount = items.fold(0, (sum, item) => sum + item.quantity),
      isEmpty = items.isEmpty;
  final int subtotal, itemCount;
  final bool isEmpty;
  int get deliveryFee => subtotal == 0 || subtotal >= 5000 ? 0 : 200;
  int get total => subtotal + deliveryFee;
}
