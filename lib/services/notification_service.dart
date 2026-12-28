import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../firebase_options.dart';

@pragma('vm:entry-point')
Future<void> shopEaseBackgroundMessage(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Android displays notification payloads itself. Do not display a duplicate,
  // touch widgets, or attach a message to whichever account happens to be cached.
}

class ReceivedNotification {
  ReceivedNotification(RemoteMessage message)
    : id = message.messageId ?? '${message.sentTime}:${message.data}',
      title = message.notification?.title ?? message.data['title'] ?? 'ShopEase',
      body = message.notification?.body ?? message.data['body'] ?? '',
      receivedAt = DateTime.now();

  final String id, title, body;
  final DateTime receivedAt;
}

class NotificationService extends ChangeNotifier {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  // This feature targets Android phones. Other platforms keep the shop usable.
  bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  final _foreground = StreamController<ReceivedNotification>.broadcast();
  final _openRequests = StreamController<void>.broadcast();
  final List<ReceivedNotification> _items = [];
  final _fcm = FirebaseMessaging.instance;
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  bool _started = false, _busy = false, _loggingOut = false;
  String? _uid, _token, _error;
  AuthorizationStatus? _permission;
  RemoteMessage? _pendingOpen;
  Future<void> _tokenWrites = Future<void>.value();

  List<ReceivedNotification> get items => List.unmodifiable(_items);
  Stream<ReceivedNotification> get foreground => _foreground.stream;
  Stream<void> get openRequests => _openRequests.stream;
  bool get busy => _busy;
  String? get token => _token;
  String? get error => _error;
  bool get allowed => _permission == AuthorizationStatus.authorized ||
      _permission == AuthorizationStatus.provisional;
  String get permissionLabel => !supported
      ? 'Push notifications are available in the Android app.'
      : _permission == null
      ? 'Permission has not been checked.'
      : allowed
      ? 'Notifications are allowed on this phone.'
      : 'Notifications are not allowed. Enable them below or in phone settings.';

  void start() {
    if (_started || !supported) return;
    _started = true;
    FirebaseMessaging.onMessage.listen((message) => _receive(message));
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      _pendingOpen = message;
      _receive(message, open: true);
    });
    _fcm.onTokenRefresh.listen(
      (token) => unawaited(_queueToken(token)),
      onError: (Object error) => _report(error),
    );
    _auth.authStateChanges().listen((user) {
      final previousUid = _uid;
      _uid = user?.uid;
      if (previousUid != _uid) {
        _items.clear();
        _token = null;
        _error = null;
        if (previousUid != null) _pendingOpen = null;
        notifyListeners();
      }
      _loggingOut = false;
      if (user != null) {
        unawaited(refresh());
        final pending = _pendingOpen;
        if (pending != null) _receive(pending, open: true);
      }
    });
    unawaited(_loadInitialMessage());
  }

  Future<void> _loadInitialMessage() async {
    try {
      final message = await _fcm.getInitialMessage();
      if (message == null) return;
      _pendingOpen = message;
      _receive(message, open: true);
    } catch (error) {
      _report(error);
    }
  }

  void _receive(RemoteMessage message, {bool open = false}) {
    final uid = _auth.currentUser?.uid;
    if (uid == null || _loggingOut) return;
    // A trusted sender should include userId when sending account-specific data.
    final target = message.data['userId'];
    if (target != null && target != uid) {
      if (open) _pendingOpen = null;
      return;
    }
    final item = ReceivedNotification(message);
    if (!_items.any((existing) => existing.id == item.id)) {
      _items.insert(0, item);
      if (_items.length > 50) _items.removeLast();
      notifyListeners();
      if (!open) _foreground.add(item);
    }
    if (open) _openRequests.add(null);
  }

  bool takePendingOpen() {
    if (_pendingOpen == null || _auth.currentUser == null) return false;
    _pendingOpen = null;
    return true;
  }

  Future<void> refresh({bool requestPermission = false}) async {
    if (!supported || _busy || _loggingOut) return;
    final owner = _auth.currentUser?.uid;
    if (owner == null) return;
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      final settings = requestPermission
          ? await _fcm.requestPermission(alert: true, badge: true, sound: true)
          : await _fcm.getNotificationSettings();
      _permission = settings.authorizationStatus;
      if (allowed && _auth.currentUser?.uid == owner && !_loggingOut) {
        final token = await _fcm.getToken().timeout(const Duration(seconds: 15));
        if (token == null) {
          throw const NotificationException('No device token yet. Please try again.');
        }
        if (_auth.currentUser?.uid != owner || _loggingOut) return;
        await _queueToken(token);
      }
    } catch (error) {
      _report(error);
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> _queueToken(String token) {
    final owner = _auth.currentUser?.uid;
    if (owner == null || _loggingOut) return Future<void>.value();
    // Serialize refresh writes so older tokens cannot overwrite newer tokens.
    final task = _tokenWrites.then((_) async {
      if (_auth.currentUser?.uid != owner || _loggingOut) return;
      _token = token;
      notifyListeners();
      // One active phone token per account for this prototype. No credentials
      // are embedded in the app: trusted senders obtain this token server-side.
      await _db.collection('users').doc(owner).set({
        'fcmToken': token,
        'fcmTokenUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true)).timeout(const Duration(seconds: 15));
    });
    _tokenWrites = task.catchError((Object error) => _report(error));
    return _tokenWrites;
  }

  Future<void> unregisterBeforeSignOut() async {
    if (!supported) return;
    final owner = _auth.currentUser?.uid;
    final token = _token;
    _loggingOut = true;
    try {
      // Invalidate the token before sign-out so a later account cannot receive
      // account-specific pushes sent to the previous account's token.
      await _fcm.deleteToken().timeout(const Duration(seconds: 15));
    } catch (_) {
      _loggingOut = false;
      throw const NotificationException(
        'Could not disconnect notifications. Reconnect and try logging out again.',
      );
    }
    _token = null;
    _items.clear();
    _pendingOpen = null;
    notifyListeners();
    if (owner == null || token == null) return;
    try {
      await _db.runTransaction((transaction) async {
        final ref = _db.collection('users').doc(owner);
        final doc = await transaction.get(ref);
        // Another phone may have registered since this phone last saved.
        if (doc.data()?['fcmToken'] == token) {
          transaction.update(ref, {
            'fcmToken': FieldValue.delete(),
            'fcmTokenUpdatedAt': FieldValue.serverTimestamp(),
          });
        }
      }).timeout(const Duration(seconds: 10));
    } catch (_) {
      // The old server token is already invalidated; cleanup can be retried later.
    }
  }

  void _report(Object error) {
    _error = error is NotificationException
        ? error.message
        : error is TimeoutException
        ? 'Notification setup timed out. Check your internet and retry.'
        : error is FirebaseException && error.code == 'permission-denied'
        ? 'Device token could not be saved. Check your Firestore users rules.'
        : 'Could not finish notification setup. Check your connection and retry.';
    notifyListeners();
  }
}

class NotificationException implements Exception {
  const NotificationException(this.message);
  final String message;
  @override
  String toString() => message;
}
