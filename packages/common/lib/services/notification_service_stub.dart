/// Stub implementation of NotificationService for web platform
/// This avoids importing firebase_messaging which has web compilation issues
library;
import 'package:common/api/api_client.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final ApiClient _api = ApiClient();
  bool _initialized = false;
  String _appType = 'user';

  Future<void> initialize({String appType = 'user'}) async {
    _appType = appType;
    if (_initialized) return;
    
    // Web platform: notifications not supported
    print('[FCM] Skipping notification initialization on web platform');
    _initialized = true;
  }
}

