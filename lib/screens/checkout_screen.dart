import 'package:flutter/material.dart';
import '../models/cart_totals.dart';
import '../services/auth_service.dart';
import '../services/order_notifier.dart';
import '../services/shop_service.dart';
import '../shop_widgets.dart';
import '../theme.dart';
import '../utils/money.dart';
import '../validators.dart';
import '../widgets.dart';
import 'product_list_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});
  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(), _phone = TextEditingController();
  final _city = TextEditingController(), _address = TextEditingController();
  final _shop = ShopService();
  late Future<CheckoutData> _checkout;
  late final String _orderId;
  bool _placing = false;

  @override
  void initState() {
    super.initState();
    _checkout = _shop.loadCheckout();
    _orderId = _shop.newOrderId();
    _prefillName();
  }

  Future<void> _prefillName() async {
    final name = await AuthService.instance.fetchName();
    if (mounted && _name.text.isEmpty && name != null) {
      _name.text = name;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _city.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _place() async {
    if (_placing) {
      return;
    } // synchronous guard also covers very fast double taps
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) {
      return;
    }
    setState(() => _placing = true);
    try {
      final id = await _shop.placeOrder(
        orderId: _orderId,
        address: {
          'name': _name.text.trim(),
          'phone': _phone.text.trim(),
          'city': _city.text.trim(),
          'street': _address.text.trim(),
        },
      );
      await OrderNotifier.show(id); // NEW: notification (never throws)
      if (!mounted) {
        return;
      }
      // Return to the list; Back cannot return to a submitted checkout.
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const ProductListScreen()),
        (_) => false,
      );
      showMessage(context, 'Order placed! ID: $id');
    } catch (e) {
      if (mounted) {
        showMessage(context, ShopService.message(e));
        setState(() {
          _placing = false;
          _checkout = _shop.loadCheckout();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_placing,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Checkout'),
        automaticallyImplyLeading: !_placing,
      ),
      body: SafeArea(
        top: false,
        child: FutureBuilder<CheckoutData>(
          future: _checkout,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return ShopStatus(
                message: ShopService.message(snapshot.error!),
                onRetry: () => setState(() => _checkout = _shop.loadCheckout()),
              );
            }
            final totals = CartTotals(snapshot.data!.items);
            if (totals.isEmpty) {
              return const ShopStatus(
                message: 'Your cart is empty. Add a product first.',
              );
            }
            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _form,
                child: AbsorbPointer(
                  absorbing: _placing,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Where should we deliver?',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Enter your delivery details below.',
                        style: TextStyle(color: AppColors.muted),
                      ),
                      const SizedBox(height: 24),
                      AppTextField(
                        controller: _name,
                        label: 'Full name',
                        icon: Icons.person_outline,
                        keyboardType: TextInputType.name,
                        action: TextInputAction.next,
                        autofillHints: const [AutofillHints.name],
                        validator: (v) => Validators.requiredField(v, 'name'),
                      ),
                      const SizedBox(height: 16),
                      AppTextField(
                        controller: _phone,
                        label: 'Phone (03xxxxxxxxx)',
                        icon: Icons.phone_outlined,
                        keyboardType: TextInputType.phone,
                        action: TextInputAction.next,
                        autofillHints: const [
                          AutofillHints.telephoneNumberNational,
                        ],
                        validator: Validators.phone,
                      ),
                      const SizedBox(height: 16),
                      AppTextField(
                        controller: _city,
                        label: 'City',
                        icon: Icons.location_city_outlined,
                        action: TextInputAction.next,
                        validator: (v) => Validators.requiredField(v, 'city'),
                      ),
                      const SizedBox(height: 16),
                      AppTextField(
                        controller: _address,
                        label: 'Street address',
                        icon: Icons.home_outlined,
                        keyboardType: TextInputType.streetAddress,
                        action: TextInputAction.done,
                        autofillHints: const [AutofillHints.streetAddressLine1],
                        validator: (v) =>
                            Validators.requiredField(v, 'address'),
                      ),
                      const SizedBox(height: 24),
                      const ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          Icons.payments_outlined,
                          color: AppColors.navy,
                        ),
                        title: Text('Cash on Delivery'),
                        subtitle: Text('Pay when your order arrives'),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        '${totals.itemCount} items in ${snapshot.data!.items.length} product lines',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 12),
                      TotalsPanel(
                        subtotal: money(totals.subtotal),
                        delivery: totals.deliveryFee == 0
                            ? 'Free'
                            : money(totals.deliveryFee),
                        total: money(totals.total),
                        child: FilledButton(
                          onPressed: _placing ? null : _place,
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: _placing
                                ? const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      ),
                                      SizedBox(width: 12),
                                      Flexible(child: Text('Placing order...')),
                                    ],
                                  )
                                : const Text('Place order'),
                          ),
                        ),
                      ),
                      if (_placing)
                        const Padding(
                          padding: EdgeInsets.only(top: 12),
                          child: Text(
                            'Keep this screen open while your order is being sent.',
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
}
