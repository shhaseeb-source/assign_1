import 'cart_item.dart';

class CartTotals {
  CartTotals(List<CartItem> items, {this.storePickup = false})
    : subtotal = items.fold(0, (sum, item) => sum + item.lineTotal),
      itemCount = items.fold(0, (sum, item) => sum + item.quantity),
      isEmpty = items.isEmpty;
  final int subtotal, itemCount;
  final bool isEmpty, storePickup;
  int get deliveryFee => storePickup || subtotal == 0 || subtotal >= 5000 ? 0 : 200;
  int get total => subtotal + deliveryFee;
}
