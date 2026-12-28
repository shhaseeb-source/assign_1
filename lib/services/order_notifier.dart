import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Order notification: 1. create a channel, 2. build it, 3. show it.
/// Android 13+ also needs the user's permission (asked once).
class OrderNotifier {
  OrderNotifier._();

  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;
  static bool _asked = false;

  static const _channel = AndroidNotificationChannel(
    'orders',
    'Orders',
    description: 'Updates about your orders',
    importance: Importance.defaultImportance,
  );

  static AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  /// Call once in main(). Sets up the plugin and creates the "Orders" channel.
  static Future<void> init() async {
    try {
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      );
      // Tapping the notification opens the app by default.
      await _plugin.initialize(settings: settings,);
      await _android?.createNotificationChannel(_channel); // 1. channel
      _ready = true;
    } catch (_) {
      // Notifications are optional: the shop keeps working without them.
    }
  }

  /// Shows the Allow / Don't allow dialog on Android 13+ (only once per run).
  static Future<void> requestPermission() async {
    if (!_ready || _asked) {
      return;
    }
    _asked = true;
    try {
      await _android?.requestNotificationsPermission();
    } catch (_) {}
  }

  static Future<void> show(String orderId, {String? pickupPointName}) async {
    if (!_ready) {
      return;
    }
    try {
      // No permission? Then do nothing, ordering must still work.
      if (!(await _android?.areNotificationsEnabled() ?? false)) {
        return;
      }
      await _plugin.show(
        id: 1001,
        title: 'Order placed',
        body: pickupPointName == null
            ? 'Order $orderId: delivery in 3–5 days.'
            : 'Ready for pickup at $pickupPointName in 2 days.',
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _channel.id,
            _channel.name,
            channelDescription: _channel.description,
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
            autoCancel: true,
          ),
        ),
      );// 3. show
    } catch (_) {}
  }
}
