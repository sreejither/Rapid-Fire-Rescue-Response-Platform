import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// Background message handler (must be top-level function)
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('🔔 Background message: ${message.notification?.title}');
}

class NotificationService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  static Future<void> initialize() async {
    // Request permission
    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // Register background handler (Skip on Web)
    if (!kIsWeb) {
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
    }

    // Handle foreground messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint('🔔 Foreground message: ${message.notification?.title}');
      // In a real app, show a local notification here using flutter_local_notifications
    });

    // Get FCM token (send this to backend to target this device)
    try {
      if (!kIsWeb) {
        final token = await _messaging.getToken();
        debugPrint('📱 FCM Token: $token');
      }
    } catch (e) {
      debugPrint('📱 FCM Token error: $e');
    }
  }

  static Future<String?> getFcmToken() => _messaging.getToken();
}
