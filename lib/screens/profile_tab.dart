import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/auth_service.dart';
import '../services/settings_service.dart';
import '../shop_widgets.dart';
import '../theme.dart';
import '../validators.dart';
import '../widgets.dart';

/// Shows the user's email and lets them edit name, phone, city and address.
/// Data lives in users/{uid}, the same document created at sign-up.
/// Made-up address: replace with your own email while testing.
const supportEmail = 'support@shopease.pk';

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});
  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _city = TextEditingController();
  final _address = TextEditingController();
  bool _loading = true;
  bool _saving = false;
  String? _loadError;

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

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final data = await AuthService.instance.fetchProfile();
      if (!mounted) {
        return; // the screen was closed while Firestore was answering
      }
      _name.text = (data['name'] as String?) ?? '';
      _phone.text = (data['phone'] as String?) ?? '';
      _city.text = (data['city'] as String?) ?? '';
      _address.text = (data['address'] as String?) ?? '';
      setState(() => _loading = false);
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadError = AuthService.message(e);
        });
      }
    }
  }

  Future<void> _save() async {
    if (_saving) {
      return;
    }
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) {
      return;
    }
    setState(() => _saving = true);
    try {
      await AuthService.instance.updateProfile(
        name: _name.text.trim(),
        phone: _phone.text.trim(),
        city: _city.text.trim(),
        address: _address.text.trim(),
      );
      if (mounted) {
        showMessage(context, 'Profile saved');
      }
    } catch (e) {
      if (mounted) {
        showMessage(context, 'Could not save, try again');
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _share() async {
    try {
      await Share.share('I shop on ShopEase. Try it!');
    } catch (_) {
      if (mounted) {
        showMessage(context, 'Could not open the share sheet');
      }
    }
  }

  Future<void> _contactSupport() async {
    final uri = Uri.parse(
      'mailto:$supportEmail?subject=${Uri.encodeComponent('ShopEase help')}',
    );
    try {
      final opened = await launchUrl(uri);
      if (!opened && mounted) {
        showMessage(context, 'No email app found');
      }
    } catch (_) {
      if (mounted) {
        showMessage(context, 'No email app found');
      }
    }
  }

  Future<void> _logout() async {
    try {
      // ProductListScreen listens to auth changes and returns to Login.
      await AuthService.instance.signOut();
    } catch (e) {
      if (mounted) {
        showMessage(context, AuthService.message(e));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_loadError != null) {
      return ShopStatus(
        message: 'Could not load profile.\n$_loadError',
        onRetry: _load,
        icon: Icons.wifi_off_rounded,
      );
    }
    final email = AuthService.instance.currentUser?.email ?? '';
    final initial = _name.text.trim().isNotEmpty
        ? _name.text.trim()[0].toUpperCase()
        : (email.isNotEmpty ? email[0].toUpperCase() : '?');
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: CircleAvatar(
                radius: 34,
                backgroundColor: AppColors.orange,
                child: Text(
                  initial,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              email,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 24),
            AppTextField(
              controller: _name,
              label: 'Full name',
              icon: Icons.person_outline,
              keyboardType: TextInputType.name,
              action: TextInputAction.next,
              validator: Validators.name,
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _phone,
              label: 'Phone (03xxxxxxxxx)',
              icon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              action: TextInputAction.next,
              validator: Validators.phone,
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _city,
              label: 'City',
              icon: Icons.location_city_outlined,
              action: TextInputAction.next,
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _address,
              label: 'Street address',
              icon: Icons.home_outlined,
              keyboardType: TextInputType.streetAddress,
              action: TextInputAction.done,
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Save profile',
              loading: _saving,
              onPressed: _save,
            ),
            const SizedBox(height: 32),
            const Text(
              'Settings',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            ValueListenableBuilder<ThemeMode>(
              valueListenable: SettingsService.themeMode,
              builder: (_, mode, __) => SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.dark_mode_outlined),
                title: const Text('Dark mode'),
                value: mode == ThemeMode.dark,
                onChanged: SettingsService.setDark,
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.share_outlined),
              title: const Text('Share ShopEase'),
              onTap: _share,
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.support_agent_outlined),
              title: const Text('Contact support'),
              onTap: _contactSupport,
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.logout),
              title: const Text('Log out'),
              onTap: _logout,
            ),
          ],
        ),
      ),
    );
  }
}
