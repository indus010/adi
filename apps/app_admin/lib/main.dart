import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'utils/theme.dart';
import 'screens/login_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/management_screens.dart';
import 'screens/charts_screens.dart';
import 'screens/metrics_screens.dart';
import 'screens/support_groups_management_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Error handling for app initialization
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    print('Flutter Error: ${details.exception}');
    print('Stack trace: ${details.stack}');
  };
  
  runApp(const ProviderScope(child: AdminDashboardApp()));
}

class AdminDashboardApp extends StatefulWidget {
  const AdminDashboardApp({super.key});

  @override
  State<AdminDashboardApp> createState() => _AdminDashboardAppState();
}

class _AdminDashboardAppState extends State<AdminDashboardApp> {
  bool _isDarkMode = false;
  bool _themeLoaded = false;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _initializeRouter();
    _loadTheme();
    // Check for theme changes periodically
    _startThemeListener();
  }

  void _initializeRouter() {
    _router = GoRouter(
      initialLocation: '/login',
      errorBuilder: (context, state) {
        final router = GoRouter.of(context);
        return Scaffold(
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 64, color: Colors.red),
                const SizedBox(height: 16),
                Text('Navigation Error: ${state.error}'),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => router.go('/login'),
                  child: const Text('Go to Login'),
                ),
              ],
            ),
          ),
        );
      },
      redirect: (context, state) {
        // Simplified redirect - always allow login page
        // For other pages, let them handle auth checks themselves
        if (state.matchedLocation == '/login') {
          return null;
        }
        
        // For all other routes, allow navigation
        // The individual pages will check auth and redirect if needed
        return null;
      },
      routes: [
        GoRoute(
          path: '/login',
          builder: (context, state) => const AdminLoginScreen(),
        ),
        GoRoute(
          path: '/',
          builder: (context, state) => const DashboardShell(),
        ),
        GoRoute(path: '/users', builder: (context, state) => const UserManagementScreen()),
        GoRoute(path: '/counsellors', builder: (context, state) => const CounsellorManagementScreen()),
        GoRoute(path: '/doctors', builder: (context, state) => const DoctorManagementScreen()),
        GoRoute(path: '/sessions', builder: (context, state) => const SessionManagementScreen()),
        GoRoute(path: '/support-groups', builder: (context, state) => const SupportGroupsManagementScreen()),
        GoRoute(path: '/finance', builder: (context, state) => const FinanceReportsScreen()),
        GoRoute(path: '/flags', builder: (context, state) => const FlagsSafetyScreen()),
        GoRoute(path: '/settings', builder: (context, state) => const SettingsScreen()),
        GoRoute(path: '/profile', builder: (context, state) => const ProfileScreen()),
        // Charts
        GoRoute(path: '/bar-chart', builder: (context, state) => const BarChartPage()),
        GoRoute(path: '/line-chart', builder: (context, state) => const LineChartPage()),
        GoRoute(path: '/pie-chart', builder: (context, state) => const PieChartPage()),
        GoRoute(path: '/profile-bar-chart', builder: (context, state) => const ProfileBarChartPage()),
        // Metrics
        GoRoute(path: '/metrics/active-doctors', builder: (context, state) => const ActiveDoctorsMetricsScreen()),
        GoRoute(path: '/metrics/inactive-doctors', builder: (context, state) => const InactiveDoctorsMetricsScreen()),
        GoRoute(path: '/metrics/active-counsellors', builder: (context, state) => const ActiveCounsellorsMetricsScreen()),
        GoRoute(path: '/metrics/inactive-counsellors', builder: (context, state) => const InactiveCounsellorsMetricsScreen()),
        GoRoute(path: '/metrics/daily-sessions', builder: (context, state) => const DailySessionsMetricsScreen()),
        GoRoute(path: '/metrics/total-sessions', builder: (context, state) => const DailySessionsMetricsScreen()), // Redirect to same screen
        GoRoute(path: '/metrics/total-revenue', builder: (context, state) => const TotalRevenueMetricsScreen()),
        GoRoute(path: '/metrics/revenue-from-counsellors', builder: (context, state) => const RevenueFromCounsellorsMetricsScreen()),
        GoRoute(path: '/metrics/revenue-per-doctor', builder: (context, state) => const RevenuePerDoctorMetricsScreen()),
        GoRoute(path: '/metrics/active-users', builder: (context, state) => const ActiveUsersMetricsScreen()),
        GoRoute(path: '/metrics/new-users-today', builder: (context, state) => const NewUsersTodayMetricsScreen()),
      ],
    );
  }

  void _startThemeListener() {
    // Check for theme changes every second when app is active
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) {
        _checkThemeChange();
        _startThemeListener();
      }
    });
  }

  Future<void> _loadTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isDark = prefs.getBool('dark_mode') ?? false;
      setState(() {
        _isDarkMode = isDark;
        _themeLoaded = true;
      });
    } catch (e) {
      setState(() {
        _themeLoaded = true;
      });
    }
  }

  Future<void> _checkThemeChange() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isDark = prefs.getBool('dark_mode') ?? false;
      if (isDark != _isDarkMode) {
        setState(() {
          _isDarkMode = isDark;
        });
      }
    } catch (e) {
      // Handle error
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_themeLoaded) {
      return const MaterialApp(
        home: Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      );
    }
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'Admin Dashboard',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,
      routerConfig: _router,
      builder: (context, child) {
        // Ensure we always have a widget to render
        if (child == null) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: MediaQuery.of(context).textScaler.clamp(
              minScaleFactor: 0.8,
              maxScaleFactor: 1.2,
            ),
          ),
          child: child,
        );
      },
    );
  }
}