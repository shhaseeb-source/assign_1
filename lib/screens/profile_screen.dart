import 'package:flutter/material.dart';

import '../services/profile_service.dart';
import '../services/shop_service.dart';
import '../shop_widgets.dart';
import '../theme.dart';
import '../validators.dart';
import '../widgets.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _service = ProfileService();
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _city = TextEditingController();
  final _address = TextEditingController();
  UserProfile? _profile;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _city.dispose();
    _address.dispose();
    super.dispose();
  }

  String _message(Object error) => error is ProfileException
      ? error.message
      : ShopService.message(error);

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final profile = await _service.load();
      if (!mounted) return;
      _name.text = profile.name;
      _phone.text = profile.phone;
      _city.text = profile.city;
      _address.text = profile.address;
      setState(() {
        _profile = profile;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = _message(error);
        _loading = false;
      });
    }
  }

  Future<void> _save() async {
    if (_saving || _profile == null) return;
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await _service.save(
        ownerId: _profile!.uid,
        name: _name.text,
        phone: _phone.text,
        city: _city.text,
        address: _address.text,
      );
      if (!mounted) return;
      setState(() => _saving = false);
      showMessage(context, 'Profile saved successfully');
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      showMessage(context, _message(error));
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        automaticallyImplyLeading: !_saving,
      ),
      body: SafeArea(
        top: false,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? ShopStatus(message: _error!, onRetry: _load)
            : _buildForm(),
      ),
    ),
  );

  Widget _buildForm() => SingleChildScrollView(
    padding: const EdgeInsets.all(20),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(
                child: CircleAvatar(
                  radius: 40,
                  backgroundColor: AppColors.navy,
                  child: Icon(Icons.person_outline, size: 44, color: Colors.white),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Your account details',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              const Text(
                'Keep your contact details up to date.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 24),
              TextFormField(
                initialValue: _profile!.email,
                readOnly: true,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.email_outlined),
                  helperText: 'Your sign-in email is shown here.',
                ),
              ),
              const SizedBox(height: 16),
              AbsorbPointer(
                absorbing: _saving,
                child: Column(
                  children: [
                    AppTextField(
                      controller: _name,
                      label: 'Full name',
                      icon: Icons.person_outline,
                      keyboardType: TextInputType.name,
                      action: TextInputAction.next,
                      autofillHints: const [AutofillHints.name],
                      validator: Validators.name,
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      controller: _phone,
                      label: 'Phone (optional)',
                      icon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      action: TextInputAction.next,
                      autofillHints: const [AutofillHints.telephoneNumberNational],
                      validator: (value) => value == null || value.trim().isEmpty
                          ? null
                          : Validators.phone(value),
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      controller: _city,
                      label: 'City (optional)',
                      icon: Icons.location_city_outlined,
                      action: TextInputAction.next,
                      autofillHints: const [AutofillHints.addressCity],
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      controller: _address,
                      label: 'Street address (optional)',
                      icon: Icons.home_outlined,
                      keyboardType: TextInputType.streetAddress,
                      action: TextInputAction.done,
                      autofillHints: const [AutofillHints.streetAddressLine1],
                      onSubmitted: (_) => _save(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              PrimaryButton(
                label: 'Save profile',
                loading: _saving,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
