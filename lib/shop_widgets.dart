import 'package:flutter/material.dart';
import 'theme.dart';

class ProductImage extends StatelessWidget {
  const ProductImage({super.key, required this.url, required this.label});
  final String url, label;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(16),
    child: Image.network(
      url,
      fit: BoxFit.cover,
      width: double.infinity,
      semanticLabel: label,
      loadingBuilder: (context, child, progress) => progress == null
          ? child
          : const ColoredBox(
              color: AppColors.field,
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            ),
      errorBuilder: (_, error, trace) => const ColoredBox(
        color: AppColors.field,
        child: Center(
          child: Icon(
            Icons.shopping_bag_outlined,
            size: 40,
            color: AppColors.muted,
          ),
        ),
      ),
    ),
  );
}

class ShopStatus extends StatelessWidget {
  const ShopStatus({
    super.key,
    required this.message,
    this.onRetry,
    this.icon = Icons.shopping_bag_outlined,
  });
  final String message;
  final VoidCallback? onRetry;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 56, color: AppColors.muted),
          const SizedBox(height: 16),
          Text(message, textAlign: TextAlign.center),
          if (onRetry != null) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Tap to retry'),
            ),
          ],
        ],
      ),
    ),
  );
}

class TotalsPanel extends StatelessWidget {
  const TotalsPanel({
    super.key,
    required this.subtotal,
    required this.delivery,
    required this.total,
    required this.child,
  });
  final String subtotal, delivery, total;
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _row('Subtotal', subtotal),
        const SizedBox(height: 8),
        _row('Delivery', delivery),
        const Divider(height: 24),
        _row('Total', total, bold: true),
        const SizedBox(height: 16),
        SizedBox(width: double.infinity, child: child),
      ],
    ),
  );
  Widget _row(String name, String value, {bool bold = false}) => Row(
    children: [
      Expanded(child: Text(name)),
      const SizedBox(width: 8),
      Flexible(
        child: Text(
          value,
          textAlign: TextAlign.end,
          style: TextStyle(
            fontSize: bold ? 20 : 14,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
          ),
        ),
      ),
    ],
  );
}
