import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart';

/// Top-level handler for background/terminated push messages.
/// Must be a top-level function (not inside a class).
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Firebase must be initialized before using it here
  await Firebase.initializeApp();
  debugPrint('[FCM] Background message: ${message.notification?.title}');
  // We only show local notifications for foreground; background ones are shown
  // automatically by the OS. This handler keeps the app alive for data-only messages.
}

class NotificationService {
  static final FlutterLocalNotificationsPlugin _localNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  /// Notification channel ID and name (Android)
  static const String _channelId = 'mindconnect_channel';
  static const String _channelName = 'Notificaciones de MindConnect';

  /// Counter to give each notification a unique ID so they don't overwrite
  static int _notificationIdCounter = 0;

  static Future<void> initialize() async {
    // 1. Init Firebase (safe to call multiple times)
    try {
      await Firebase.initializeApp();
    } catch (e) {
      debugPrint('[FCM] Firebase ya estaba inicializado o error: $e');
    }

    // 2. Register background handler (must be top-level fn)
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // 3. Request permissions (critical for iOS and Android 13+)
    final settings = await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      provisional: false,
      sound: true,
    );
    debugPrint('[FCM] Permiso: ${settings.authorizationStatus}');

    // 4. Android: create the notification channel explicitly
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      importance: Importance.max,
      playSound: true,
    );
    await _localNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    // 5. Init flutter_local_notifications
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings();
    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );
    await _localNotificationsPlugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse details) {
        debugPrint('[FCM] Notificación pulsada payload: ${details.payload}');
      },
    );

    // 6. Foreground messages → show local notification banner
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint('[FCM] Foreground: ${message.notification?.title}');
      _showLocalNotification(message);
    });

    // 7. Background tap → app was in background and user tapped notification
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint('[FCM] Opened from background: ${message.data}');
    });

    // 8. Terminated tap → app was killed and user tapped notification
    final RemoteMessage? initialMessage =
        await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      debugPrint('[FCM] App abierta desde notificación (terminada): ${initialMessage.data}');
    }

    // 9. Listen for FCM token refreshes and update backend automatically
    FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
      debugPrint('[FCM] Token renovado: ${newToken.substring(0, 20)}...');
      await _onTokenRefresh(newToken);
    });
  }

  /// Called whenever the FCM token changes. Override at app level if needed.
  /// Stores the callback so auth_provider can register its sync function.
  static Function(String token)? _tokenRefreshCallback;

  static void setTokenRefreshCallback(Function(String token) callback) {
    _tokenRefreshCallback = callback;
  }

  static Future<void> _onTokenRefresh(String newToken) async {
    if (_tokenRefreshCallback != null) {
      _tokenRefreshCallback!(newToken);
    }
  }

  /// Returns the current FCM token. Returns null if unavailable.
  static Future<String?> getToken() async {
    try {
      final token = await FirebaseMessaging.instance.getToken();
      debugPrint('[FCM] Token: ${token?.substring(0, 20)}...');
      return token;
    } catch (e) {
      debugPrint('[FCM] Error obteniendo token: $e');
      return null;
    }
  }

  /// Show a local notification banner for a foreground FCM message.
  static Future<void> _showLocalNotification(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;

    // Unique ID avoids overwriting previous notifications
    final int id = ++_notificationIdCounter;

    final AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      _channelId,
      _channelName,
      importance: Importance.max,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    final NotificationDetails details = NotificationDetails(
      android: androidDetails,
      iOS: const DarwinNotificationDetails(),
    );

    await _localNotificationsPlugin.show(
      id: id,
      title: notification.title ?? '',
      body: notification.body ?? '',
      notificationDetails: details,
      payload: message.data.toString(),
    );
  }

  /// Schedule a local notification at a future date (requires timezone package).
  /// Left as stub; push reminders are handled server-side via reminder_service.py.
  static Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
  }) async {
    // TODO: implement with flutter_local_notifications + timezone if needed.
    debugPrint('[FCM] scheduleNotification no implementado aún.');
  }
}
