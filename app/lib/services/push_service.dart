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
    await Firebase.initializeApp();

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
    await messaging.requestPermission(alert: true, badge: true, sound: true);

    // register this phone with the server
    currentToken = await messaging.getToken();
    if (currentToken != null) {
      await _register(api, currentToken!);
    }
    // token can change; keep the server updated
    messaging.onTokenRefresh.listen((token) {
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
      debugPrint('FCM token registered with server');
    } catch (e) {
      // server may be off right now; Settings has a retry button
      debugPrint('Could not register FCM token: $e');
    }
  }

  /// Try registering again (used by the Settings screen).
  static Future<bool> registerAgain(ApiService api) async {
    try {
      currentToken ??= await FirebaseMessaging.instance.getToken();
      if (currentToken == null) return false;
      await api.registerToken(currentToken!, 'Android phone');
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> _showForeground(RemoteMessage message) async {
    final notification = message.notification;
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
