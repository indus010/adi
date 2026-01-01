/// Notification service for FCM push notifications and local notifications.
/// Uses conditional imports to avoid firebase_messaging on web platform
library;
export 'package:common/services/notification_service_stub.dart'
    if (dart.library.io) 'package:common/services/notification_service_io.dart';

