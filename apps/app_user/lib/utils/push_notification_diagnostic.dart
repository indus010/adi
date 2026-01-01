/// Diagnostic tool for push notifications in Flutter app
/// Add this to your app to check notification setup
library;
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:common/services/notification_service.dart';
import 'package:common/api/api_client.dart';

class PushNotificationDiagnostic {
  static Future<Map<String, dynamic>> runDiagnostic() async {
    final results = <String, dynamic>{};
    
    print('=' * 80);
    print('PUSH NOTIFICATION DIAGNOSTIC');
    print('=' * 80);
    print('');
    
    // 1. Check Firebase Messaging
    print('1. FIREBASE MESSAGING');
    print('-' * 80);
    try {
      final fcm = FirebaseMessaging.instance;
      results['firebase_messaging'] = 'available';
      print('✅ Firebase Messaging available');
      
      // Check token
      try {
        final token = await fcm.getToken();
        if (token != null) {
          results['device_token'] = token;
          results['device_token_length'] = token.length;
          print('✅ Device token obtained: ${token.substring(0, 50)}...');
        } else {
          results['device_token'] = null;
          print('❌ Device token is null');
        }
      } catch (e) {
        results['device_token_error'] = e.toString();
        print('❌ Error getting device token: $e');
      }
    } catch (e) {
      results['firebase_messaging'] = 'error';
      results['firebase_error'] = e.toString();
      print('❌ Firebase Messaging error: $e');
    }
    print('');
    
    // 2. Check Notification Permissions
    print('2. NOTIFICATION PERMISSIONS');
    print('-' * 80);
    try {
      final fcm = FirebaseMessaging.instance;
      final settings = await fcm.getNotificationSettings();
      results['permission_status'] = settings.authorizationStatus.toString();
      
      switch (settings.authorizationStatus) {
        case AuthorizationStatus.authorized:
          print('✅ Notifications authorized');
          break;
        case AuthorizationStatus.denied:
          print('❌ Notifications denied');
          break;
        case AuthorizationStatus.notDetermined:
          print('⚠️  Notifications not determined (need to request)');
          break;
        case AuthorizationStatus.provisional:
          print('⚠️  Notifications provisional');
          break;
      }
    } catch (e) {
      results['permission_error'] = e.toString();
      print('❌ Error checking permissions: $e');
    }
    print('');
    
    // 3. Check Local Notifications
    print('3. LOCAL NOTIFICATIONS');
    print('-' * 80);
    try {
      final plugin = FlutterLocalNotificationsPlugin();
      final androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      final iosInit = DarwinInitializationSettings();
      final initSettings = InitializationSettings(
        android: androidInit,
        iOS: iosInit,
      );
      
      final initialized = await plugin.initialize(initSettings);
      if (initialized == true) {
        results['local_notifications'] = 'initialized';
        print('✅ Local notifications initialized');
      } else {
        results['local_notifications'] = 'failed';
        print('❌ Local notifications initialization failed');
      }
    } catch (e) {
      results['local_notifications'] = 'error';
      results['local_notifications_error'] = e.toString();
      print('❌ Local notifications error: $e');
    }
    print('');
    
    // 4. Check Notification Service
    print('4. NOTIFICATION SERVICE');
    print('-' * 80);
    try {
      final service = NotificationService();
      results['notification_service'] = 'available';
      print('✅ NotificationService available');
      
      // Try to initialize (might fail if Firebase not set up)
      try {
        await service.initialize(onNotificationTap: (payload) {
          // Handle notification tap during diagnostic run
          print('🔔 Notification tapped: $payload');
        });
        results['notification_service_initialized'] = true;
        print('✅ NotificationService initialized');
      } catch (e) {
        results['notification_service_initialized'] = false;
        results['notification_service_error'] = e.toString();
        print('⚠️  NotificationService initialization: $e');
      }
    } catch (e) {
      results['notification_service'] = 'error';
      results['notification_service_error'] = e.toString();
      print('❌ NotificationService error: $e');
    }
    print('');
    
    // 5. Check API Client
    print('5. API CLIENT');
    print('-' * 80);
    try {
      final _ = ApiClient();
      results['api_client'] = 'available';
      print('✅ ApiClient available');
      print('   Base URL: ${ApiClient.base}');
    } catch (e) {
      results['api_client'] = 'error';
      results['api_client_error'] = e.toString();
      print('❌ ApiClient error: $e');
    }
    print('');
    
    // 6. Check Notification Channel
    print('6. NOTIFICATION CHANNEL');
    print('-' * 80);
    const channelId = 'soul_support_channel';
    results['channel_id'] = channelId;
    print('✅ Channel ID: $channelId');
    print('   (Should match backend Firebase config)');
    print('');
    
    print('=' * 80);
    print('DIAGNOSTIC COMPLETE');
    print('=' * 80);
    print('');
    print('SUMMARY:');
    print('  Device Token: ${results['device_token'] != null ? "✅" : "❌"}');
    print('  Permissions: ${results['permission_status']?.toString().contains('authorized') == true ? "✅" : "❌"}');
    print('  Local Notifications: ${results['local_notifications'] == 'initialized' ? "✅" : "❌"}');
    print('  Notification Service: ${results['notification_service_initialized'] == true ? "✅" : "❌"}');
    
    return results;
  }
}

