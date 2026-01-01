import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:firebase_core/firebase_core.dart';
import 'package:common/api/api_client.dart';
import 'package:common/utils/app_logger.dart';
import 'package:common/services/notification_service.dart';
import 'screens/counselor_dashboard.dart';
import 'screens/login_screen.dart';

// Global logger instance for app_counsellor
final appLogger = AppLogger('COUNSELLOR_APP');

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  appLogger.info('=== COUNSELLOR APP STARTING ===');
  appLogger.debug('Initializing Counsellor App...');
  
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
  
  // Initialize notifications for counsellor app
  try {
    await NotificationService().initialize(appType: 'counsellor');
    appLogger.info('Notification service initialized');
  } catch (e) {
    appLogger.warning('Notification service initialization failed: $e');
  }
  
  // Auto-detect backend port on startup
  try {
    final detectedUrl = await ApiClient.detectBackendPort();
    appLogger.info('Backend detected at: $detectedUrl');
    // Small delay to ensure detection is fully complete
    await Future.delayed(const Duration(milliseconds: 100));
  } catch (e) {
    appLogger.warning('Port detection failed, using default: $e');
  }

  // Force portrait orientation for mobile
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(const CounselorApp());
}

class CounselorApp extends StatelessWidget {
  const CounselorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Counselor Portal',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6C63FF),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        cardTheme: const CardThemeData(elevation: 2),
        // Mobile-optimized theme
        appBarTheme: const AppBarTheme(centerTitle: false, elevation: 0),
        // Optimize touch targets for mobile
        materialTapTargetSize: MaterialTapTargetSize.padded,
      ),
      home: const AuthWrapper(),
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  final ApiClient _api = ApiClient();
  bool _checking = true;
  bool _isAuthenticated = false;

  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    try {
      // First check if backend is reachable
      final isBackendHealthy = await ApiClient.checkBackendHealth();
      if (!isBackendHealthy) {
        appLogger.warning('Backend not reachable during auth check');
        if (mounted) {
          setState(() {
            _isAuthenticated = false;
            _checking = false;
          });
        }
        return;
      }
      
      // Check if user is logged in and is a counselor
      final profile = await _api.getCounsellorProfile().timeout(
        const Duration(seconds: 5),
        onTimeout: () => throw TimeoutException('Auth check timed out'),
      );
      if (mounted) {
        setState(() {
          // Profile is a Map, so check if it's not empty
          _isAuthenticated = profile.isNotEmpty;
          _checking = false;
        });
      }
    } catch (e) {
      appLogger.debug('Auth check failed (expected if not logged in): $e');
      if (mounted) {
        setState(() {
          _isAuthenticated = false;
          _checking = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return _isAuthenticated 
        ? const CounselorDashboard() 
        : const LoginScreen();
  }
}
