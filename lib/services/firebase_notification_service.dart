import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';

import '../core/constants/app_constants.dart';
import '../firebase_options.dart';
import 'storage_service.dart';

/// Android notification channel shared by foreground and background isolates.
const AndroidNotificationChannel _kHighImportanceChannel =
    AndroidNotificationChannel(
      AppConstants.notificationChannelId,
      AppConstants.notificationChannelName,
      description: AppConstants.notificationChannelDescription,
      importance: Importance.high,
    );

const NotificationDetails _kNotificationDetails = NotificationDetails(
  android: AndroidNotificationDetails(
    AppConstants.notificationChannelId,
    AppConstants.notificationChannelName,
    channelDescription: AppConstants.notificationChannelDescription,
    importance: Importance.high,
    priority: Priority.high,
    icon: '@mipmap/ic_launcher',
  ),
  iOS: DarwinNotificationDetails(
    presentAlert: true,
    presentBadge: true,
    presentSound: true,
  ),
);

/// Extracts display title/body from either a notification+data payload or a
/// data-only FCM payload.
({String title, String body}) extractNotificationContent(
  RemoteMessage message,
) {
  final notification = message.notification;
  final data = message.data;

  String pick(List<Object?> candidates) {
    for (final value in candidates) {
      final text = value?.toString().trim() ?? '';
      if (text.isNotEmpty) {
        return text;
      }
    }
    return '';
  }

  final body = pick([
    notification?.body,
    data['body'],
    data['message'],
    data['notification_body'],
  ]);

  final rawTitle = pick([
    notification?.title,
    data['title'],
    data['notification_title'],
  ]);

  final title = rawTitle.isNotEmpty
      ? rawTitle
      : (body.isNotEmpty ? 'Digi ICU' : '');

  return (title: title, body: body);
}

int _notificationIdFor(RemoteMessage message) {
  final trackedId = int.tryParse(
    message.data['test_notification_id']?.toString() ?? '',
  );
  if (trackedId != null) {
    return trackedId;
  }
  return message.messageId?.hashCode ?? message.hashCode;
}

/// Top-level handler invoked when a push notification arrives while the app is
/// in the background or terminated.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  }

  // Notification+data messages are displayed by the OS in background/terminated.
  // Data-only messages must be displayed explicitly via local notifications.
  if (message.notification != null) {
    return;
  }

  final content = extractNotificationContent(message);
  if (content.title.isEmpty && content.body.isEmpty) {
    return;
  }

  final localNotifications = FlutterLocalNotificationsPlugin();
  const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
  const darwinSettings = DarwinInitializationSettings();
  const initSettings = InitializationSettings(
    android: androidSettings,
    iOS: darwinSettings,
  );

  await localNotifications.initialize(settings: initSettings);

  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    await localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_kHighImportanceChannel);
  }

  await localNotifications.show(
    id: _notificationIdFor(message),
    title: content.title,
    body: content.body,
    notificationDetails: _kNotificationDetails,
    payload: jsonEncode(message.data),
  );
}

/// Singleton service that manages Firebase Cloud Messaging (FCM) tokens,
/// permissions, background/terminated taps, and foreground local notifications.
class FirebaseNotificationService extends GetxService {
  static FirebaseNotificationService get to =>
      Get.find<FirebaseNotificationService>();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  /// Currently cached FCM registration token, if available.
  final RxString fcmToken = ''.obs;

  /// Optional callback invoked when the user taps a notification
  /// (ready to send `clicked_at` updates to the backend).
  void Function(Map<String, dynamic> data)? onNotificationTap;

  /// Optional callback invoked when a foreground notification is received
  /// (ready to send `delivered_at` updates to the backend).
  void Function(RemoteMessage message)? onNotificationReceived;

  /// Optional callback invoked when FCM rotates the device token.
  void Function(String token)? onTokenRefreshCallback;

  /// Initializes permissions, local notifications, listeners, and FCM token.
  Future<FirebaseNotificationService> init() async {
    await _requestPermissions();
    await _initLocalNotifications();
    await _configureForegroundPresentation();
    _registerMessageListeners();
    await _syncFcmToken();
    await _handleInitialMessage();
    return this;
  }

  Future<void> _requestPermissions() async {
    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      await _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
    }
  }

  Future<void> _initLocalNotifications() async {
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
    );

    await _localNotifications.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: _onLocalNotificationTap,
    );

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      await _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(_kHighImportanceChannel);
    }
  }

  Future<void> _configureForegroundPresentation() async {
    await _messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  void _registerMessageListeners() {
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      _dispatchNotificationTap(message.data);
    });
    _messaging.onTokenRefresh.listen((token) async {
      await _saveToken(token);
      onTokenRefreshCallback?.call(token);
    });
  }

  Future<void> _handleInitialMessage() async {
    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      _dispatchNotificationTap(initialMessage.data);
    }
  }

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    onNotificationReceived?.call(message);

    final hasNotificationBlock = message.notification != null;

    // On iOS, notification+data messages are presented by APNs via
    // setForegroundNotificationPresentationOptions. Data-only messages are not,
    // so we display them with a local notification.
    if (!kIsWeb &&
        defaultTargetPlatform == TargetPlatform.iOS &&
        hasNotificationBlock) {
      return;
    }

    final content = extractNotificationContent(message);
    if (content.title.isEmpty && content.body.isEmpty) {
      return;
    }

    await showLocalNotification(
      id: _notificationIdFor(message),
      title: content.title,
      body: content.body,
      payload: jsonEncode(message.data),
    );
  }

  /// Displays a local notification immediately on the high-importance channel.
  Future<void> showLocalNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    await _localNotifications.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: _kNotificationDetails,
      payload: payload,
    );
  }

  void _onLocalNotificationTap(NotificationResponse response) {
    final rawPayload = response.payload;
    if (rawPayload == null || rawPayload.isEmpty) {
      return;
    }

    try {
      final decoded = jsonDecode(rawPayload);
      if (decoded is Map<String, dynamic>) {
        _dispatchNotificationTap(decoded);
      }
    } catch (e) {
      debugPrint('Failed to decode notification payload: $e');
    }
  }

  void _dispatchNotificationTap(Map<String, dynamic> data) {
    final callback = onNotificationTap;
    if (callback != null) {
      callback(data);
    }
  }

  /// Returns the cached FCM token, loading from storage or requesting from FCM
  /// if not yet available. Returns an empty string if unavailable.
  Future<String> getOrFetchToken() async {
    if (fcmToken.value.isNotEmpty) {
      return fcmToken.value;
    }

    if (Get.isRegistered<StorageService>()) {
      final stored =
          StorageService.to.prefs.getString(AppConstants.prefFcmToken) ?? '';
      if (stored.isNotEmpty) {
        fcmToken.value = stored;
        return stored;
      }
    }

    await _syncFcmToken();
    return fcmToken.value;
  }

  Future<void> _syncFcmToken() async {
    try {
      // On iOS, APNs token may not be ready immediately (e.g. on simulator or
      // right after first permission prompt).
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
        final apnsToken = await _messaging.getAPNSToken();
        if (apnsToken == null || apnsToken.isEmpty) {
          debugPrint('APNs token not yet available; skipping FCM getToken.');
          return;
        }
      }

      final token = await _messaging.getToken();
      if (token != null && token.isNotEmpty) {
        await _saveToken(token);
      }
    } catch (e) {
      debugPrint('Failed to fetch FCM token: $e');
    }
  }

  Future<void> _saveToken(String token) async {
    fcmToken.value = token;
    if (Get.isRegistered<StorageService>()) {
      await StorageService.to.setString(AppConstants.prefFcmToken, token);
    }
  }

  /// Subscribes this device to an FCM [topic].
  Future<void> subscribeToTopic(String topic) {
    return _messaging.subscribeToTopic(topic);
  }

  /// Unsubscribes this device from an FCM [topic].
  Future<void> unsubscribeFromTopic(String topic) {
    return _messaging.unsubscribeFromTopic(topic);
  }
}
