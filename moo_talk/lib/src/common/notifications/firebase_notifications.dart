import 'dart:developer';

import 'package:firebase_messaging/firebase_messaging.dart';

class NotificationManager {
  static bool _initialized = false;

  static Future<void> initialize() async {
    if (_initialized) return;

    try {
      final settings = await FirebaseMessaging.instance.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional) {
        log(
          'FCM notifications permission granted: ${settings.authorizationStatus}',
        );
      } else {
        log(
          'FCM notifications permission denied or restricted: ${settings.authorizationStatus}',
        );
      }
    } catch (exception, stack) {
      log(
        'Failed to request FCM notification permissions: $exception',
        error: exception,
        stackTrace: stack,
      );
    }

    FirebaseMessaging.onMessage.listen((message) {
      final title = message.notification?.title ?? 'New message';
      final body = message.notification?.body ?? '';
      log('FCM foreground message: $title - $body');
    });

    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      log('FCM opened app from notification: ${message.messageId}');
    });

    _initialized = true;
  }

  static Future<void> subscribeUserChannel(int userId) async {
    final topic = 'user_$userId';
    await FirebaseMessaging.instance.subscribeToTopic(topic);
    log('Subscribed to FCM topic: $topic');
  }

  static Future<void> unsubscribeUserChannel(int userId) async {
    final topic = 'user_$userId';
    await FirebaseMessaging.instance.unsubscribeFromTopic(topic);
    log('Unsubscribed from FCM topic: $topic');
  }
}
