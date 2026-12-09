import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/product.dart';
import '../services/auth_service.dart';
import '../services/shop_service.dart';
import '../shop_widgets.dart';
import '../theme.dart';
import '../utils/money.dart';
import '../widgets.dart';
import 'cart_screen.dart';
import 'login_screen.dart';
import 'image_credits_screen.dart';
import 'product_detail_screen.dart';
import 'profile_screen.dart';

class ProductListScreen extends StatefulWidget {
  const ProductListScreen({super.key});
  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  final _shop = ShopService();
  late Future<List<Product>> _products;
  StreamSubscription<User?>? _authListener;
  bool _redirecting = false;

  @override
  void initState() {
    super.initState();
    _products = AuthService.instance.currentUser == null
        ? Future.value(<Product>[])
        : _shop.loadProducts();
    // Signing out clears every protected route, including an open cart/detail.
    _authListener = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user == null && mounted) {
        _goToLogin();
      }
    });
  }

  @override
  void dispose() {
    _authListener?.cancel();
    super.dispose();
  }

  void _goToLogin() {
    if (_redirecting) {
      return;
    }
    _redirecting = true;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  void _reload() => setState(() => _products = _shop.loadProducts());

  Future<void> _logout() async {
    try {
      await AuthService.instance.signOut();
      if (mounted) {
        _goToLogin();
      }
    } catch (e) {
      if (mounted) {
        showMessage(context, AuthService.message(e));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('ShopEase'),
      actions: [
        IconButton(
          tooltip: 'My profile',
          icon: const Icon(Icons.person_outline),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const ProfileScreen()),
          ),
        ),
        IconButton(
          tooltip: 'My cart',
          icon: const Icon(Icons.shopping_cart_outlined),
          onPressed: () => Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const CartScreen())),
        ),
        PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'credits') {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ImageCreditsScreen()),
              );
            } else {
              _logout();
            }
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'credits', child: Text('Image credits')),
            const PopupMenuItem(value: 'logout', child: Text('Log out')),
          ],
        ),
      ],
    ),
    body: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.navy,
            borderRadius: BorderRadius.circular(24),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your everyday favourites',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Free delivery on orders of Rs 5,000 or more',
                style: TextStyle(color: Colors.white70),
              ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<List<Product>>(
            future: _products,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return ShopStatus(
                  message:
                      'Could not load products.\n${ShopService.message(snapshot.error!)}',
                  onRetry: _reload,
                  icon: Icons.wifi_off_rounded,
                );
              }
              final products = snapshot.data ?? [];
              if (products.isEmpty) {
                return ShopStatus(
                  message: 'No products yet.',
                  onRetry: _reload,
                );
              }
              return RefreshIndicator(
                onRefresh: () async {
                  _reload();
                  try {
                    await _products;
                  } catch (_) {
                    /* FutureBuilder shows retry. */
                  }
                },
                child: GridView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    // Grow cards with system font size to keep text readable.
                    mainAxisExtent:
                        260 + (MediaQuery.textScalerOf(context).scale(36) - 36),
                  ),
                  itemCount: products.length,
                  itemBuilder: (_, i) => _ProductCard(
                    product: products[i],
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              ProductDetailScreen(productId: products[i].id),
                        ),
                      );
                    },
                  ),
                ),
              );
            },
          ),
        ),
      ],
    ),
  );
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.product, required this.onTap});
  final Product product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    color: Colors.white,
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: SizedBox(
                width: double.infinity,
                child: ProductImage(
                  url: product.imageUrl,
                  label: product.title,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              product.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              money(product.price),
              style: const TextStyle(
                color: AppColors.navy,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              product.stock == 0 ? 'Out of stock' : product.category,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: product.stock == 0 ? AppColors.error : AppColors.muted,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
