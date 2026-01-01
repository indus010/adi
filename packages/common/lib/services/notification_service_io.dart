/// Notification service implementation for mobile platforms (iOS/Android)
library;
import 'dart:convert';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:common/api/api_client.dart';

// Top-level function for background message handler
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  print('[FCM] Background message received: ${message.messageId}');
  print('[FCM] Background message data: ${message.data}');
  print('[FCM] Background message notification: ${message.notification?.title} - ${message.notification?.body}');
  
  // Initialize local notifications for background messages
  final FlutterLocalNotificationsPlugin localNotifications = FlutterLocalNotificationsPlugin();
  
  const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
  const iosSettings = DarwinInitializationSettings();
  const initSettings = InitializationSettings(
    android: androidSettings,
    iOS: iosSettings,
  );
  
  await localNotifications.initialize(initSettings);
  
  // Note: Notification channel will be created automatically when we show a notification
  // with the channel ID 'soul_support_channel' in AndroidNotificationDetails
  
  // Show notification for background messages
  // FCM automatically shows notifications when app is in background/terminated,
  // but we can also show a local notification for consistency
  if (message.notification != null) {
    const androidDetails = AndroidNotificationDetails(
      'soul_support_channel',
      'Soul Support Notifications',
      channelDescription: 'Notifications for chat messages and updates',
      importance: Importance.high,
      priority: Priority.high,
      showWhen: true,
      enableVibration: true,
      playSound: true,
    );
    
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    
    const notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );
    
    await localNotifications.show(
      message.hashCode,
      message.notification?.title ?? 'Soul Support',
      message.notification?.body ?? '',
      notificationDetails,
      payload: message.data.toString(),
    );
    
    print('[FCM] Background notification shown');
  }
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final ApiClient _api = ApiClient();

  bool _initialized = false;
  String _appType = 'user'; // Default to 'user'
  
  // Callback for handling notification navigation (set by app)
  Function(Map<String, dynamic>)? onNotificationTap;

  /// Initialize notification service
  /// [appType] - 'user' or 'counsellor'
  /// [onNotificationTap] - Optional callback for handling notification taps
  Future<void> initialize({
    String appType = 'user',
    Function(Map<String, dynamic>)? onNotificationTap,
  }) async {
    this.onNotificationTap = onNotificationTap;
    _appType = appType;
    if (_initialized) {
      print('[FCM] Notification service already initialized');
      return;
    }

    try {
      print('[FCM] Starting notification service initialization...');
      
      // Request permission
      print('[FCM] Requesting notification permissions...');
      NotificationSettings settings = await _fcm.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        print('[FCM] ✅ Notification permission granted');
      } else {
        print('[FCM] ❌ Notification permission denied: ${settings.authorizationStatus}');
        return;
      }

      // Initialize local notifications
      print('[FCM] Initializing local notifications...');
      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosSettings = DarwinInitializationSettings();
      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      final initialized = await _localNotifications.initialize(
        initSettings,
        onDidReceiveNotificationResponse: _onNotificationTapped,
      );
      
      if (initialized != true) {
        print('[FCM] ❌ Local notifications initialization returned false or null');
        return;
      }
      
      print('[FCM] ✅ Local notifications initialized');
      
      // Create notification channel for Android (required for Android 8.0+)
      // Explicitly create the channel to ensure it exists before showing notifications
      final androidImplementation = _localNotifications
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      
      if (androidImplementation != null) {
        print('[FCM] Creating Android notification channel...');
        // Create notification channel explicitly
        const androidChannel = AndroidNotificationChannel(
          'soul_support_channel', // id
          'Soul Support Notifications', // name
          description: 'Notifications for chat messages and updates',
          importance: Importance.high,
          playSound: true,
          enableVibration: true,
        );
        
        await androidImplementation.createNotificationChannel(androidChannel);
        print('[FCM] ✅ Android notification channel created: soul_support_channel');
      } else {
        print('[FCM] ⚠️  Android implementation not available (might be iOS/web)');
      }
      
      print('[FCM] ✅ Notification service initialized');

      // Get FCM token
      print('[FCM] Getting FCM token...');
      String? token = await _fcm.getToken();
      if (token != null) {
        print('[FCM] ✅ Device token obtained: ${token.substring(0, 20)}...');
        await _registerToken(token);
      } else {
        print('[FCM] ⚠️  No FCM token available');
      }

      // Listen for token refresh
      _fcm.onTokenRefresh.listen((newToken) {
        print('[FCM] Token refreshed: ${newToken.substring(0, 20)}...');
        _registerToken(newToken);
      });

      // Handle foreground messages
      print('[FCM] Setting up foreground message handler...');
      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

      // Handle notification taps when app is in background
      print('[FCM] Setting up background notification tap handler...');
      FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);

      // Handle notification tap when app is terminated (check on startup)
      print('[FCM] Checking for initial notification...');
      final initialMessage = await _fcm.getInitialMessage();
      if (initialMessage != null) {
        print('[FCM] App opened from terminated state via notification');
        // Delay to ensure app is fully initialized
        Future.delayed(const Duration(seconds: 1), () {
          _handleNotificationTap(initialMessage);
        });
      }

      // Handle background messages
      print('[FCM] Setting up background message handler...');
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      _initialized = true;
      print('[FCM] ✅ Notification service fully initialized and ready');
    } catch (e, stackTrace) {
      print('[FCM] ❌ ERROR initializing notification service: $e');
      print('[FCM] Stack trace: $stackTrace');
      _initialized = false;
      rethrow;
    }
  }

  /// Detect current platform
  String _detectPlatform() {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'android';
      case TargetPlatform.iOS:
        return 'ios';
      default:
        return 'android'; // Default fallback
    }
  }

  Future<void> _registerToken(String token) async {
    try {
      final platform = _detectPlatform();
      await _api.registerDeviceToken(
        token: token,
        platform: platform,
        appType: _appType,
      );
      print('[FCM] Device token registered with backend (platform: $platform)');
    } catch (e) {
      print('[FCM] Error registering token: $e');
    }
  }

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    print('[FCM] Received foreground message: ${message.messageId}');
    print('[FCM] Foreground message data: ${message.data}');
    print('[FCM] Foreground message notification: ${message.notification?.title} - ${message.notification?.body}');

    try {
      // Show local notification when app is in foreground
      // FCM doesn't automatically show notifications when app is in foreground
      // Pass data as JSON string for proper parsing when tapped
      final payload = jsonEncode(message.data);
      await _showLocalNotification(
        title: message.notification?.title ?? 'Soul Support',
        body: message.notification?.body ?? '',
        payload: payload,
      );
      
      print('[FCM] Foreground notification shown successfully');
    } catch (e) {
      print('[FCM] ERROR showing foreground notification: $e');
      print('[FCM] Stack trace: ${StackTrace.current}');
    }
  }

  Future<void> _showLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    try {
      print('[FCM] Attempting to show local notification: title=$title, body=$body');
      
      const androidDetails = AndroidNotificationDetails(
        'soul_support_channel',  // Channel ID - must match backend Firebase config
        'Soul Support Notifications',
        channelDescription: 'Notifications for chat messages and updates',
        importance: Importance.high,
        priority: Priority.high,
        showWhen: true,
        enableVibration: true,
        playSound: true,
        icon: '@mipmap/ic_launcher',
      );

      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      const notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      // Generate unique notification ID based on timestamp
      final notificationId = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      
      print('[FCM] Showing notification with ID: $notificationId');
      await _localNotifications.show(
        notificationId,
        title,
        body,
        notificationDetails,
        payload: payload,
      );
      
      print('[FCM] Local notification shown successfully: id=$notificationId, title=$title');
    } catch (e) {
      print('[FCM] ERROR in _showLocalNotification: $e');
      print('[FCM] Stack trace: ${StackTrace.current}');
      rethrow;
    }
  }

  void _onNotificationTapped(NotificationResponse response) {
    print('[FCM] Local notification tapped: ${response.payload}');
    try {
      // Parse payload if it's a string representation of a map
      if (response.payload != null && response.payload!.isNotEmpty) {
        // Try to parse as JSON if it looks like JSON
        if (response.payload!.startsWith('{')) {
          final data = jsonDecode(response.payload!) as Map<String, dynamic>;
          _handleNotificationData(data);
        } else {
          // If not JSON, try to extract data from the payload string
          print('[FCM] Payload is not JSON, skipping navigation');
        }
      }
    } catch (e) {
      print('[FCM] Error parsing notification payload: $e');
    }
  }

  void _handleNotificationTap(RemoteMessage message) {
    print('[FCM] Firebase notification tapped: ${message.messageId}');
    print('[FCM] Notification data: ${message.data}');
    _handleNotificationData(message.data);
  }

  void _handleNotificationData(Map<String, dynamic> data) {
    print('[FCM] Handling notification data: $data');
    
    // Check if this is a call_accepted notification
    final notificationType = data['type'] as String?;
    if (notificationType == 'call_accepted') {
      final callId = data['call_id'];
      final callType = data['call_type'] as String? ?? 'voice';
      final providerName = data['provider_name'] as String?;
      
      if (callId != null) {
        print('[FCM] Call accepted notification: call_id=$callId, type=$callType');
        
        // Use callback if provided, otherwise print warning
        if (onNotificationTap != null) {
          onNotificationTap!({
            'type': 'call_accepted',
            'call_id': callId,
            'call_type': callType,
            'provider_name': providerName,
          });
        } else {
          print('[FCM] ⚠️ No notification tap handler registered. Callback is null.');
        }
      } else {
        print('[FCM] ⚠️ Call accepted notification missing call_id');
      }
    } else {
      print('[FCM] Notification type: $notificationType (not handling)');
    }
  }
}

