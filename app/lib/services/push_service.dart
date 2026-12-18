import 'dart:io';
import 'dart:typed_data';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'api_service.dart';

/// Channel ID for call-style insistent seat alerts.
/// Using a versioned ID because Android caches channel audio settings once created.
const String _callChannelId = 'seat_alerts_call_v1';
const String _callChannelName = 'Seat Alerts (Call Ring)';
const int _flagInsistent = 4; // Android Notification.FLAG_INSISTENT

final FlutterLocalNotificationsPlugin _localNotifications =
    FlutterLocalNotificationsPlugin();

const AndroidNotificationChannel _callChannel = AndroidNotificationChannel(
  _callChannelId,
  _callChannelName,
  description: 'Continuous call-style ringing alerts when a CEnT-S seat opens',
  importance: Importance.max,
  playSound: true,
  enableVibration: true,
  audioAttributesUsage: AudioAttributesUsage.notificationRingtone,
);

Future<void> _ensureLocalReady() async {
  const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
  await _localNotifications.initialize(
    const InitializationSettings(android: androidInit),
    onDidReceiveNotificationResponse: _onNotificationAction,
    onDidReceiveBackgroundNotificationResponse: _onNotificationAction,
  );
  await _localNotifications
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(_callChannel);
}

@pragma('vm:entry-point')
void _onNotificationAction(NotificationResponse response) {
  if (response.id != null) {
    _localNotifications.cancel(response.id!);
  } else {
    _localNotifications.cancelAll();
  }
}

/// Top-level background handler for data-only FCM messages.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  await _ensureLocalReady();
  debugPrint('[FCM] Background push received: ${message.data}');
  await PushService.showCallAlert(message);
}

/// Handles push notifications on the phone.
///
/// - Asks for notification permission
/// - Gets the FCM token and sends it to the server
/// - Shows a call-style insistent (looping ring + vibration) notification
///   in foreground, background, and terminated states.
class PushService {
  static String? currentToken;

  static Future<void> init(ApiService api) async {
    debugPrint('[FCM] Initializing Firebase...');
    await Firebase.initializeApp();
    debugPrint('[FCM] Firebase initialized');

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    await _ensureLocalReady();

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

    // push arrived while the app is open
    FirebaseMessaging.onMessage.listen((message) {
      debugPrint('[FCM] Foreground push received: ${message.data}');
      showCallAlert(message);
    });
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

  static Future<void> showCallAlert(RemoteMessage message) async {
    final title =
        message.notification?.title ??
        message.data['title']?.toString() ??
        'CEnT-S Seat Alert!';
    final body =
        message.notification?.body ??
        message.data['body']?.toString() ??
        'A seat just opened. Open now to book!';

    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        _callChannelId,
        _callChannelName,
        channelDescription:
            'Continuous call-style ringing alerts when a CEnT-S seat opens',
        importance: Importance.max,
        priority: Priority.max,
        category: AndroidNotificationCategory.call,
        audioAttributesUsage: AudioAttributesUsage.notificationRingtone,
        playSound: true,
        enableVibration: true,
        vibrationPattern: Int64List.fromList([0, 1200, 600, 1200, 600, 1200]),
        fullScreenIntent: true,
        ongoing: true,
        autoCancel: true,
        visibility: NotificationVisibility.public,
        additionalFlags: Int32List.fromList(<int>[_flagInsistent]),
        actions: const <AndroidNotificationAction>[
          AndroidNotificationAction(
            'dismiss_alert',
            'Stop Alert',
            cancelNotification: true,
          ),
        ],
      ),
    );

    await _localNotifications.show(
      1001, // fixed ID so multiple alerts update rather than stacking infinite rings
      title,
      body,
      details,
    );
  }
}
