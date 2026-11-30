import 'package:flutter/material.dart';

import '../services/notification_service.dart';
import '../theme.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen>
    with WidgetsBindingObserver {
  final _notifications = NotificationService.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _notifications.start();
    _notifications.refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _notifications.refresh();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _notifications,
    builder: (context, _) => PopScope(
      canPop: !_notifications.busy,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Notification Settings'),
          automaticallyImplyLeading: !_notifications.busy,
        ),
        body: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text('Notifications on this phone',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              const Text(
                'These preferences apply to this phone, including after you sign out or restart the app.',
                style: TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 20),
              if (_notifications.busy) const LinearProgressIndicator(),
              if (_notifications.settingsReady) ...[
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Push notifications'),
                  subtitle: const Text('Receive ShopEase messages on this phone.'),
                  value: _notifications.pushEnabled,
                  onChanged: !_notifications.supported || _notifications.busy
                      ? null
                      : (value) => _notifications.setPushEnabled(value),
                ),
                const Divider(),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Alerts while using the app'),
                  subtitle: const Text('Show a pop-up alert when a new message arrives while ShopEase is open.'),
                  value: _notifications.foregroundAlerts,
                  onChanged: !_notifications.supported || _notifications.busy ||
                          !_notifications.pushEnabled
                      ? null
                      : (value) => _notifications.setForegroundAlerts(value),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Turning off in-app alerts keeps received messages in the Notifications list. Phone notification sound and lock-screen display are controlled by Android.',
                  style: TextStyle(color: AppColors.muted),
                ),
              ],
              const SizedBox(height: 24),
              Text(_notifications.permissionLabel),
              if (_notifications.error != null) ...[
                const SizedBox(height: 12),
                Text(_notifications.error!,
                  style: const TextStyle(color: AppColors.error)),
              ],
              const SizedBox(height: 16),
              if (_notifications.supported)
                OutlinedButton.icon(
                  onPressed: _notifications.busy
                      ? null
                      : () => _notifications.refresh(
                          requestPermission: _notifications.pushEnabled),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry / check phone permission'),
                ),
              const SizedBox(height: 12),
              const Text(
                'If Android blocks notifications, open phone Settings > Apps > ShopEase > Notifications and allow them, then return here.',
                style: TextStyle(color: AppColors.muted),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
