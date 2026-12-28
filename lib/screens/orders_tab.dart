import 'package:flutter/material.dart';

import '../models/order_record.dart';
import '../services/order_history_service.dart';
import '../services/shop_service.dart';
import '../shop_widgets.dart';
import '../utils/money.dart';

class OrdersTab extends StatefulWidget {
  const OrdersTab({super.key, required this.onShop});

  final VoidCallback onShop;

  @override
  State<OrdersTab> createState() => _OrdersTabState();
}

class _OrdersTabState extends State<OrdersTab> {
  final _service = OrderHistoryService();
  late Stream<OrderHistory> _orders;

  @override
  void initState() {
    super.initState();
    _orders = _service.watchMine();
  }

  void _retry() => setState(() => _orders = _service.watchMine());

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: StreamBuilder<OrderHistory>(
      stream: _orders,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ShopStatus(
            message: ShopService.message(snapshot.error!),
            icon: Icons.receipt_long_outlined,
            onRetry: _retry,
          );
        }
        final history = snapshot.data;
        if (history == null) {
          return const Center(child: CircularProgressIndicator());
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            _SummaryCard(history: history),
            if (history.fromCache || history.pending)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  history.pending
                      ? 'Syncing order updates…'
                      : 'Offline copy — order history may not be up to date.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            const SizedBox(height: 24),
            Text('Order history', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 10),
            if (history.orders.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(Icons.shopping_bag_outlined,
                        size: 52, color: Theme.of(context).colorScheme.primary),
                      const SizedBox(height: 14),
                      Text('No orders yet', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      const Text('Your purchases will appear here.',
                          textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      FilledButton(onPressed: widget.onShop,
                          child: const Text('Start shopping')),
                    ],
                  ),
                ),
              ),
            for (final order in history.orders)
              _OrderCard(key: ValueKey(order.id), order: order),
          ],
        );
      },
    ),
  );
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.history});

  final OrderHistory history;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Total orders', style: TextStyle(color: colors.onPrimaryContainer)),
                    const SizedBox(height: 6),
                    Text('${history.total}', style: Theme.of(context).textTheme.displaySmall
                        ?.copyWith(fontWeight: FontWeight.w800, color: colors.onPrimaryContainer)),
                  ],
                ),
              ),
              CircleAvatar(
                radius: 27,
                backgroundColor: colors.surface,
                foregroundColor: colors.primary,
                child: const Icon(Icons.receipt_long_rounded, size: 28),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(color: colors.onPrimaryContainer.withValues(alpha: .2)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _Count(label: 'Home delivery', count: history.deliveryCount,
                  color: colors.onPrimaryContainer)),
              Expanded(child: _Count(label: 'Store pickup', count: history.pickupCount,
                  color: colors.onPrimaryContainer)),
            ],
          ),
        ],
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count({required this.label, required this.count, required this.color});
  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('$count', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: color)),
      Text(label, style: TextStyle(color: color)),
    ],
  );
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({super.key, required this.order});

  final OrderRecord order;

  String _statusLabel(String status) => switch (status.toLowerCase()) {
    'placed' => 'Placed',
    'pending' => 'Pending',
    'processing' => 'Processing',
    'shipped' => 'Shipped',
    'ready' || 'ready_for_pickup' => 'Ready for pickup',
    'delivered' => 'Delivered',
    'collected' => 'Collected',
    'cancelled' || 'canceled' => 'Cancelled',
    _ => 'Status unavailable',
  };

  String _dateLabel(BuildContext context) {
    final date = order.createdAt?.toLocal();
    if (date == null) return 'Date unavailable';
    final localizations = MaterialLocalizations.of(context);
    return '${localizations.formatMediumDate(date)} · '
        '${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(date))}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final label = order.isPickup ? 'Store pickup' : 'Home delivery';
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        shape: const Border(),
        collapsedShape: const Border(),
        leading: CircleAvatar(
          backgroundColor: colors.secondaryContainer,
          foregroundColor: colors.onSecondaryContainer,
          child: Icon(order.isPickup ? Icons.storefront_outlined : Icons.local_shipping_outlined),
        ),
        title: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(_dateLabel(context)),
            const SizedBox(height: 4),
            Text('${order.itemCount} items · ${order.total == null ? 'Total unavailable' : money(order.total!)}'),
            const SizedBox(height: 8),
            DecoratedBox(
              decoration: BoxDecoration(color: colors.secondaryContainer,
                  borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                child: Text(_statusLabel(order.status),
                    style: TextStyle(color: colors.onSecondaryContainer, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
        children: [
          const Divider(),
          if (order.destination.isNotEmpty)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.location_on_outlined),
              title: Text(order.isPickup ? 'Pickup point' : 'Delivery address'),
              subtitle: Text(order.destination),
            ),
          for (final item in order.lines)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(item.title),
              subtitle: Text('Quantity: ${item.quantity}'),
              trailing: item.price == null ? null : Text(money(item.price! * item.quantity)),
            ),
          if (order.deliveryFee != null)
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: const Text('Delivery fee'),
              trailing: Text(order.deliveryFee == 0 ? 'Free' : money(order.deliveryFee!)),
            ),
          if (order.paymentMethod.isNotEmpty)
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: const Text('Payment'),
              trailing: Text(order.paymentMethod == 'COD' ? 'Cash on delivery' : order.paymentMethod),
            ),
        ],
      ),
    );
  }
}
