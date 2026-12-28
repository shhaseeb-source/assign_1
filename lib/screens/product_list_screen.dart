import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/order_notifier.dart';
import '../widgets.dart';
import 'cart_screen.dart';
import 'home_tab.dart';
import 'image_credits_screen.dart';
import 'login_screen.dart';
import 'profile_tab.dart';
import 'orders_tab.dart';

/// Host screen: app bar + the selected tab + bottom navigation bar.
/// Splash, Login and Checkout still open this screen, so they are unchanged.
class ProductListScreen extends StatefulWidget {
  const ProductListScreen({super.key});
  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  StreamSubscription<User?>? _authListener;
  bool _redirecting = false;
  int _tab = 0; // 0 = Home, 1 = Profile, 2 = Orders

  @override
  void initState() {
    super.initState();
    OrderNotifier.requestPermission(); // Android 13+: asks once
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
    // Keep Home and Profile alive; subscribe to orders only when shown.
    body: IndexedStack(
      index: _tab,
      children: [
        const HomeTab(),
        const ProfileTab(),
        if (_tab == 2)
          OrdersTab(
            key: ValueKey(FirebaseAuth.instance.currentUser?.uid),
            onShop: () => setState(() => _tab = 0),
          )
        else
          const SizedBox.shrink(),
      ],
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _tab,
      onDestinationSelected: (i) => setState(() => _tab = i),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home),
          label: 'Home',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline),
          selectedIcon: Icon(Icons.person),
          label: 'Profile',
        ),
        NavigationDestination(
          icon: Icon(Icons.receipt_long_outlined),
          selectedIcon: Icon(Icons.receipt_long_rounded),
          label: 'Orders',
        ),
      ],
    ),
  );
}
