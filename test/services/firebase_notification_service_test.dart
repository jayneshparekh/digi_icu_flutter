import 'package:digi_icu_flutter/services/firebase_notification_service.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('extracts title and body from notification+data payload', () {
    const message = RemoteMessage(
      notification: RemoteNotification(
        title: 'Patient Alert',
        body: 'BP reading updated',
      ),
      data: {'title': 'Fallback Title', 'message': 'Fallback Body'},
    );

    final content = extractNotificationContent(message);
    expect(content.title, 'Patient Alert');
    expect(content.body, 'BP reading updated');
  });

  test('extracts title and message from data-only payload', () {
    const message = RemoteMessage(
      data: {
        'test_notification_id': '11',
        'title': 'FCM Demo & Tracker',
        'message': 'New admission request',
      },
    );

    final content = extractNotificationContent(message);
    expect(content.title, 'FCM Demo & Tracker');
    expect(content.body, 'New admission request');
  });

  test('falls back to app title when data-only payload has body only', () {
    const message = RemoteMessage(data: {'body': 'Check patient status'});

    final content = extractNotificationContent(message);
    expect(content.title, 'Digi ICU');
    expect(content.body, 'Check patient status');
  });

  test('returns empty strings when payload has no displayable content', () {
    const message = RemoteMessage(data: {'type': 'silent_sync'});

    final content = extractNotificationContent(message);
    expect(content.title, isEmpty);
    expect(content.body, isEmpty);
  });
}
