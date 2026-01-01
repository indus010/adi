import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:common/utils/app_logger.dart';
import 'package:common/api/api_client.dart';
import 'package:common/services/notification_service.dart';

import 'screens/splash_screen.dart';
import 'screens/audio_call_screen.dart';
import 'screens/video_call_screen.dart';
import 'services/language_service.dart';
import 'services/theme_service.dart';
import 'l10n/app_localizations.dart';

// Global logger instance for app_user
final appLogger = AppLogger('USER_APP');

// Global navigator key for notification navigation
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  appLogger.info('=== USER APP STARTING ===');
  appLogger.debug('Initializing User App...');

  // Initialize Firebase (skip on web due to compatibility issues)
  try {
    if (!kIsWeb) {
      await Firebase.initializeApp();
      appLogger.info('Firebase initialized');
    } else {
      appLogger.info('Skipping Firebase initialization on web');
    }
  } catch (e) {
    appLogger.warning('Firebase initialization failed: $e');
  }

  // Initialize notifications with tap handler
  try {
    // Use `dynamic` to support both implementations exported by the
    // `common` package (web stub and IO). The signature differs across
    // builds, so dynamic invocation lets us attempt both approaches at
    // runtime without causing a static analyzer mismatch.
    final ns = NotificationService();
    try {
      // Prefer setting the field if available and then calling initialize
      // with only appType.
      (ns as dynamic).onNotificationTap = _handleNotificationTap;
      await (ns as dynamic).initialize(appType: 'user');
    } catch (_) {
      // Fallback: call initialize with the named parameter if the
      // implementation expects it on the initialize call itself.
      await (ns as dynamic).initialize(
          appType: 'user', onNotificationTap: _handleNotificationTap);
    }
    appLogger.info('Notification service initialized');
  } catch (e) {
    appLogger.warning('Notification service initialization failed: $e');
  }

  // Auto-detect backend port on startup
  try {
    final detectedUrl = await ApiClient.detectBackendPort();
    appLogger.info('Backend URL initialized: ${ApiClient.base}');
    if (detectedUrl != ApiClient.base) {
      appLogger.warning(
          'URL mismatch: detected=$detectedUrl, using=${ApiClient.base}');
    }
  } catch (e) {
    appLogger.debug('Port detection failed, using default: $e');
    appLogger.info('Using default backend URL: ${ApiClient.base}');
  }

  runApp(const MyApp());
}

/// Handle notification taps - navigates to appropriate screen based on notification type
void _handleNotificationTap(Map<String, dynamic> data) {
  final notificationType = data['type'] as String?;
  appLogger
      .info('Handling notification tap: type=$notificationType, data=$data');

  if (notificationType == 'call_accepted') {
    final callIdStr = data['call_id']?.toString();
    final callId = callIdStr != null ? int.tryParse(callIdStr) : null;
    final callType = data['call_type'] as String? ?? 'voice';
    final providerName = data['provider_name'] as String?;

    if (callId == null) {
      appLogger.warning('Call accepted notification missing valid call_id');
      return;
    }

    appLogger
        .info('Navigating to call screen: call_id=$callId, type=$callType');

    // Use navigator key to navigate (works even when app is in background)
    final navigator = navigatorKey.currentState;
    if (navigator == null) {
      appLogger.warning('Navigator not available yet, will retry after delay');
      // Retry after a short delay to allow app to initialize
      Future.delayed(const Duration(seconds: 1), () {
        _handleNotificationTap(data);
      });
      return;
    }

    // Check if user is already in a call screen with the SAME callId
    // This prevents duplicate call screens and reconnection issues
    try {
      // Use the navigator's context to check the current route
      final currentRoute = ModalRoute.of(navigator.context);
      if (currentRoute != null) {
        // Check if route settings contain call information
        final settings = currentRoute.settings;
        final routeName = settings.name ?? '';

        // Check if we're already on a call screen
        if (routeName.contains('CallScreen')) {
          appLogger.info(
              'User appears to be in a call screen, checking if same call...');

          // Check if it's the same call
          if (settings.arguments != null) {
            final args = settings.arguments;
            if (args is Map && args['callId'] == callId) {
              appLogger.info(
                  'User is already in call screen for call_id=$callId, not navigating');
              return;
            }
          }

          // Different call - log warning but proceed
          appLogger.warning(
              'User is in a different call screen, navigating to new call anyway');
        }
      }
    } catch (e) {
      // If we can't check routes, log but proceed (better to navigate than miss a call)
      appLogger.debug('Could not check current routes: $e');
    }

    // Navigate to call screen
    try {
      if (callType == 'video') {
        navigator.push(
          MaterialPageRoute(
            settings: RouteSettings(
              name: 'VideoCallScreen',
              arguments: {'callId': callId},
            ),
            builder: (_) => VideoCallScreen(
              callId: callId,
              isVideoCall: true,
              counsellorName: providerName,
            ),
          ),
        );
      } else {
        navigator.push(
          MaterialPageRoute(
            settings: RouteSettings(
              name: 'AudioCallScreen',
              arguments: {'callId': callId},
            ),
            builder: (_) => AudioCallScreen(
              callId: callId,
              isCaller: false, // User is receiving the call
              counsellorName: providerName,
            ),
          ),
        );
      }
      appLogger.info('Successfully navigated to call screen');
    } catch (e) {
      appLogger.warning('Error navigating to call screen: $e');
    }
  } else {
    appLogger.info('Notification type $notificationType not handled');
  }
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final LanguageService _languageService = LanguageService.instance;
  final ThemeService _themeService = ThemeService.instance;

  @override
  void initState() {
    super.initState();
    _languageService.addListener(_onLanguageChanged);
    _themeService.addListener(_onThemeChanged);
  }

  @override
  void dispose() {
    _languageService.removeListener(_onLanguageChanged);
    _themeService.removeListener(_onThemeChanged);
    super.dispose();
  }

  void _onLanguageChanged() {
    setState(() {});
  }

  void _onThemeChanged() {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_languageService, _themeService]),
      builder: (context, _) {
        return MaterialApp(
          key: ValueKey(
              '${_languageService.locale.toString()}_${_themeService.isDarkMode}'), // Force rebuild on locale or theme change
          navigatorKey:
              navigatorKey, // Global navigator key for notification navigation
          title: 'Soul Support',
          theme: ThemeService.lightTheme,
          darkTheme: ThemeService.darkTheme,
          themeMode:
              _themeService.isDarkMode ? ThemeMode.dark : ThemeMode.light,
          locale: _languageService.locale,
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [
            Locale('en', 'US'), // English
            Locale('te', 'IN'), // Telugu
            Locale('hi', 'IN'), // Hindi
          ],
          home: const SplashScreen(),
        );
      },
    );
  }
}
