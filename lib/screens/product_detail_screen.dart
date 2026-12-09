import 'package:flutter/material.dart';
import '../models/product.dart';
import '../services/shop_service.dart';
import '../shop_widgets.dart';
import '../theme.dart';
import '../utils/money.dart';
import '../widgets.dart';
import 'cart_screen.dart';

class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({super.key, required this.productId});
  final String productId;
  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final _shop = ShopService();
  late Future<Product> _product;
  int _quantity = 1;
  bool _adding = false;

  @override
  void initState() {
    super.initState();
    _product = _shop.loadProduct(widget.productId);
  }

  void _reload() => setState(() {
    _quantity = 1;
    _product = _shop.loadProduct(widget.productId);
  });

  Future<void> _add() async {
    if (_adding) {
      return;
    }
    setState(() => _adding = true);
    try {
      await _shop.addToCart(widget.productId, _quantity);
      if (mounted) {
        showMessage(context, 'Added to cart');
      }
    } catch (e) {
      if (mounted) {
        showMessage(context, ShopService.message(e));
      }
    } finally {
      if (mounted) {
        setState(() => _adding = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Product'),
      actions: [
        IconButton(
          tooltip: 'My cart',
          icon: const Icon(Icons.shopping_cart_outlined),
          onPressed: () => Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const CartScreen())),
        ),
      ],
    ),
    body: FutureBuilder<Product>(
      future: _product,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return ShopStatus(
            message: ShopService.message(snapshot.error!),
            onRetry: _reload,
          );
        }
        final p = snapshot.data!;
        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 270,
                width: double.infinity,
                child: ProductImage(url: p.imageUrl, label: p.title),
              ),
              const SizedBox(height: 24),
              Text(
                p.category.toUpperCase(),
                style: const TextStyle(
                  color: AppColors.muted,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                p.title,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                money(p.price),
                style: TextStyle(
                  fontSize: 24,
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                p.stock == 0
                    ? 'Out of stock'
                    : p.stock < 5
                    ? 'Only ${p.stock} left'
                    : 'In stock',
                style: TextStyle(
                  color: p.stock < 5 ? AppColors.error : AppColors.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              Text(p.description, style: const TextStyle(height: 1.6)),
              const SizedBox(height: 24),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                children: [
                  const Text(
                    'Quantity',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'Decrease quantity',
                    onPressed: !_adding && _quantity > 1
                        ? () => setState(() => _quantity--)
                        : null,
                    icon: const Icon(Icons.remove),
                  ),
                  Text(
                    '$_quantity',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'Increase quantity',
                    onPressed: !_adding && _quantity < p.stock
                        ? () => setState(() => _quantity++)
                        : null,
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.all(18),
                  ),
                  onPressed: p.stock > 0 && !_adding ? _add : null,
                  icon: _adding
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.add_shopping_cart),
                  label: Text(_adding ? 'Adding...' : 'Add to cart'),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    ),
  );
}
