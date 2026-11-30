import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/notification_service.dart';
import '../theme.dart';
import '../widgets.dart';
import 'notification_settings_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen>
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

  Future<void> _copyToken() async {
    final token = _notifications.token;
    if (token == null) return;
    await Clipboard.setData(ClipboardData(text: token));
    if (mounted) showMessage(context, 'Device token copied');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Notifications'),
      actions: [
        IconButton(
          tooltip: 'Notification settings',
          icon: const Icon(Icons.settings_outlined),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const NotificationSettingsScreen()),
          ),
        ),
      ],
    ),
    body: SafeArea(
      top: false,
      child: ListenableBuilder(
        listenable: _notifications,
        builder: (context, _) {
          final items = _notifications.items;
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Icon(Icons.notifications_outlined, size: 48, color: AppColors.navy),
              const SizedBox(height: 16),
              const Text(
                'Stay up to date',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(_notifications.permissionLabel, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              if (_notifications.error != null) ...[
                Text(_notifications.error!, style: const TextStyle(color: AppColors.error)),
                const SizedBox(height: 12),
              ],
              if (_notifications.supported && _notifications.pushEnabled)
                FilledButton.icon(
                  onPressed: _notifications.busy
                      ? null
                      : () => _notifications.refresh(requestPermission: true),
                  icon: _notifications.busy
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.notifications_active_outlined),
                  label: Text(_notifications.busy
                      ? 'Connecting...'
                      : _notifications.allowed ? 'Refresh connection' : 'Enable notifications'),
                ),
              if (_notifications.token != null)
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: const Text('Test this phone'),
                  subtitle: const Text('Use the device token to send a Firebase test message.'),
                  children: [
                    SelectableText(_notifications.token!),
                    TextButton.icon(
                      onPressed: _copyToken,
                      icon: const Icon(Icons.copy),
                      label: const Text('Copy device token'),
                    ),
                  ],
                ),
              const SizedBox(height: 24),
              const Text('Received this session', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              const Text(
                'Messages received while the app is open, or opened from a phone notification, appear here. This list clears when you sign out or restart.',
                style: TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 16),
              if (items.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: Text('No notifications yet.', textAlign: TextAlign.center),
                ),
              for (final item in items)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.notifications_outlined),
                    title: Text(item.title),
                    subtitle: Text(item.body),
                    isThreeLine: item.body.isNotEmpty,
                  ),
                ),
            ],
          );
        },
      ),
    ),
  );
}
