import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'api_service.dart';

/// Handles push notifications on the phone.
///
/// - Asks for notification permission
/// - Gets the FCM token and sends it to the server
/// - Shows a local notification when a push arrives in foreground
///   (Android does not show FCM notifications by itself in foreground)
class PushService {
  static final _local = FlutterLocalNotificationsPlugin();
  static String? currentToken;

  static Future<void> init(ApiService api) async {
    debugPrint('[FCM] Initializing Firebase...');
    await Firebase.initializeApp();
    debugPrint('[FCM] Firebase initialized');

    // local notifications, used for foreground pushes
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _local.initialize(
      const InitializationSettings(android: androidInit),
    );

    // the channel the server sends to (must match server/fcm.py)
    const channel = AndroidNotificationChannel(
      'seat_alerts',
      'Seat alerts',
      description: 'Alerts when a CEnT-S CENT@HOME seat opens',
      importance: Importance.max,
      playSound: true,
    );
    await _local
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    final messaging = FirebaseMessaging.instance;
    final perm = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    debugPrint('[FCM] Notification permission: ${perm.authorizationStatus.name}');

    // register this phone with the server
    currentToken = await messaging.getToken();
    if (currentToken != null) {
      final preview = currentToken!.length > 12
          ? '${currentToken!.substring(0, 12)}...'
          : currentToken!;
      debugPrint('[FCM] Got token: $preview');
      await _register(api, currentToken!);
    } else {
      debugPrint('[FCM] Warning: getToken() returned null');
    }
    // token can change; keep the server updated
    messaging.onTokenRefresh.listen((token) {
      debugPrint('[FCM] Token refreshed, re-registering with server...');
      currentToken = token;
      _register(api, token);
    });

    // push arrived while the app is open: show it ourselves
    FirebaseMessaging.onMessage.listen(_showForeground);
  }

  static Future<void> _register(ApiService api, String token) async {
    try {
      final name = Platform.isAndroid ? 'Android phone' : Platform.operatingSystem;
      await api.registerToken(token, name);
      debugPrint('[FCM] Token registered with server ($name)');
    } catch (e) {
      // server may be off right now; Settings has a retry button
      debugPrint('[FCM] Could not register token with server: $e');
    }
  }

  /// Try registering again (used by the Settings screen).
  static Future<bool> registerAgain(ApiService api) async {
    try {
      currentToken ??= await FirebaseMessaging.instance.getToken();
      if (currentToken == null) {
        debugPrint('[FCM] registerAgain failed: token is null');
        return false;
      }
      final name = Platform.isAndroid ? 'Android phone' : Platform.operatingSystem;
      await api.registerToken(currentToken!, name);
      debugPrint('[FCM] Manual re-registration succeeded ($name)');
      return true;
    } catch (e) {
      debugPrint('[FCM] Manual re-registration failed: $e');
      return false;
    }
  }

  static Future<void> _showForeground(RemoteMessage message) async {
    final notification = message.notification;
    debugPrint(
      '[FCM] Foreground push received: ${notification?.title ?? message.data}',
    );
    if (notification == null) return;
    await _local.show(
      message.hashCode,
      notification.title,
      notification.body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'seat_alerts',
          'Seat alerts',
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
        ),
      ),
    );
  }
}
