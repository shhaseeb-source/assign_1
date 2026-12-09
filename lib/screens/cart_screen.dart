import 'package:flutter/material.dart';
import '../models/cart_item.dart';
import '../models/cart_totals.dart';
import '../services/shop_service.dart';
import '../shop_widgets.dart';
import '../theme.dart';
import '../utils/money.dart';
import '../widgets.dart';
import 'checkout_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});
  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _shop = ShopService();
  late Stream<CartView> _cart;
  final _busy = <String>{};
  @override
  void initState() {
    super.initState();
    _cart = _shop.watchCart();
  }

  Future<void> _mutate(CartItem item, {int? change}) async {
    if (_busy.contains(item.id)) {
      return;
    }
    setState(() => _busy.add(item.id));
    try {
      if (change == null) {
        await _shop.removeItem(item.id);
      } else {
        await _shop.changeQuantity(item.id, change);
      }
    } catch (e) {
      if (mounted) {
        showMessage(context, ShopService.message(e));
      }
    } finally {
      if (mounted) {
        setState(() => _busy.remove(item.id));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('My Cart')),
    body: SafeArea(
      top: false,
      child: StreamBuilder<CartView>(
        stream: _cart,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ShopStatus(
              message: ShopService.message(snapshot.error!),
              onRetry: () => setState(() => _cart = _shop.watchCart()),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final view = snapshot.data!;
          final totals = CartTotals(view.items);
          final ready =
              !totals.isEmpty &&
              !view.fromCache &&
              !view.pending &&
              _busy.isEmpty;
          return Column(
            children: [
              if (view.fromCache || view.pending)
                Container(
                  width: double.infinity,
                  color: AppColors.field,
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    view.pending
                        ? 'Saving cart changes...'
                        : 'Saved cart shown. Connect to the internet to checkout.',
                    textAlign: TextAlign.center,
                  ),
                ),
              Expanded(
                child: totals.isEmpty
                    ? const ShopStatus(
                        message: 'Your cart is empty',
                        icon: Icons.shopping_cart_outlined,
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: view.items.length,
                        separatorBuilder: (_, index) =>
                            const SizedBox(height: 12),
                        itemBuilder: (_, i) => _cartRow(view.items[i]),
                      ),
              ),
              TotalsPanel(
                subtotal: money(totals.subtotal),
                delivery: totals.deliveryFee == 0
                    ? 'Free'
                    : money(totals.deliveryFee),
                total: money(totals.total),
                child: FilledButton(
                  onPressed: ready
                      ? () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const CheckoutScreen(),
                          ),
                        )
                      : null,
                  child: const Padding(
                    padding: EdgeInsets.all(14),
                    child: Text('Checkout'),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );

  Widget _cartRow(CartItem item) {
    final busy = _busy.contains(item.id);
    return Card(
      margin: EdgeInsets.zero,
      color: Theme.of(context).colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 72,
                  height: 72,
                  child: ProductImage(url: item.imageUrl, label: item.title),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        money(item.lineTotal),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${money(item.price)} each',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              children: [
                TextButton.icon(
                  onPressed: busy ? null : () => _mutate(item),
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Remove'),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Decrease quantity of ${item.title}',
                      onPressed: !busy && item.quantity > 1
                          ? () => _mutate(item, change: -1)
                          : null,
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text(
                      '${item.quantity}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    IconButton(
                      tooltip: 'Increase quantity of ${item.title}',
                      onPressed: busy ? null : () => _mutate(item, change: 1),
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                    if (busy)
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
