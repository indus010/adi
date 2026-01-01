import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:common/api/api_client.dart';
import 'package:common/auth/token_manager.dart';
import '../utils/responsive.dart';
import '../widgets/sidebar.dart';
import '../widgets/topbar.dart';
import '../widgets/overview_card.dart';

class DashboardShell extends StatefulWidget {
  const DashboardShell({super.key});

  @override
  State<DashboardShell> createState() => _DashboardShellState();
}

class _DashboardShellState extends State<DashboardShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _openedFromQuery = false;
  bool _checkingAuth = true;
  bool _isAuthenticated = false;

  @override
  void initState() {
    super.initState();
    _checkAuthentication();
  }

  Future<void> _checkAuthentication() async {
    try {
      final tokenManager = TokenManager();
      final token = await tokenManager.getAccessToken().timeout(
        const Duration(seconds: 2),
        onTimeout: () => null,
      );
      
      if (mounted) {
        setState(() {
          _checkingAuth = false;
          _isAuthenticated = token != null && token.isNotEmpty;
        });
        
        if (!_isAuthenticated) {
          // Redirect to login after a brief delay
          Future.delayed(const Duration(milliseconds: 100), () {
            if (mounted) {
              GoRouter.of(context).go('/login');
            }
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _checkingAuth = false;
          _isAuthenticated = false;
        });
        Future.delayed(const Duration(milliseconds: 100), () {
          if (mounted) {
            GoRouter.of(context).go('/login');
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Show loading while checking auth
    if (_checkingAuth) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }
    
    // If not authenticated, show loading (redirect will happen)
    if (!_isAuthenticated) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final params = Uri.base.queryParameters;
      if (!_openedFromQuery && params['openDrawer'] == '1') {
        _openedFromQuery = true;
        _scaffoldKey.currentState?.openDrawer();
        GoRouter.of(context).go('/');
      }
    });

    return ResponsiveBuilder(
      builder: (context, isMobile) {
        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: Theme.of(context).colorScheme.surface,
          drawer: isMobile ? const Drawer(child: Sidebar()) : null,
          body: Row(
            children: [
              if (!isMobile) const Sidebar(),
              Expanded(
                child: Column(
                  children: [
                    Topbar(
                      onMenuPressed: isMobile
                          ? () => _scaffoldKey.currentState?.openDrawer()
                          : null,
                    ),
                    const Expanded(child: DashboardOverviewScreen()),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class DashboardOverviewScreen extends StatefulWidget {
  const DashboardOverviewScreen({super.key});

  @override
  State<DashboardOverviewScreen> createState() => _DashboardOverviewScreenState();
}

class _DashboardOverviewScreenState extends State<DashboardOverviewScreen> {
  final ApiClient _api = ApiClient();
  bool _loading = true;
  Map<String, dynamic>? _stats;

  @override
  void initState() {
    super.initState();
    _loadStats();
    // Set up periodic refresh for real-time updates (every 30 seconds)
    _startAutoRefresh();
  }
  
  Timer? _refreshTimer;
  
  void _startAutoRefresh() {
    // Refresh every 30 seconds for real-time updates (reduced frequency to improve performance)
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (mounted) {
        _loadStats(silent: true);
      }
    });
  }
  
  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadStats({bool silent = false}) async {
    if (!mounted) return;
    
    setState(() {
      if (!silent) {
        _loading = true;
      }
    });

    try {
      final stats = await _api.getAdminStats().timeout(
        const Duration(seconds: 8),
        onTimeout: () => throw TimeoutException('Stats loading timed out'),
      );
      
      // Debug: Print stats to verify data
      print('=== Admin Stats received ===');
      print('Total Sessions: ${stats['total_sessions']}');
      print('Daily Sessions: ${stats['daily_sessions']}');
      print('Sessions (main): ${stats['sessions']}');
      final breakdown = stats['daily_sessions_breakdown'] as Map<String, dynamic>?;
      print('Session Breakdown: $breakdown');
      if (breakdown != null) {
        print('  Breakdown Total: ${breakdown['total']}');
        print('  Breakdown Completed: ${breakdown['completed']} (type: ${breakdown['completed']?.runtimeType})');
        print('  Breakdown Scheduled: ${breakdown['scheduled']}');
        print('  Breakdown In Progress: ${breakdown['in_progress']}');
        print('  Breakdown Inactive: ${breakdown['inactive']}');
        print('  Breakdown Pending: ${breakdown['pending']}');
        print('  Breakdown Missed: ${breakdown['missed']}');
        print('  Breakdown Cancelled: ${breakdown['cancelled']}');
        print('  Breakdown Queued: ${breakdown['queued']}');
      }
      print('Old Sessions Count: ${stats['old_sessions_count']}');
      print('=== End Admin Stats ===');
      
      if (!mounted) return;
      setState(() {
        _stats = stats;
        _loading = false;
      });
      // Debug: Verify stats were set correctly
      print('[Dashboard] Stats set - sessions=${_stats?['sessions']}, total_sessions=${_stats?['total_sessions']}');
      print('[Dashboard] Breakdown total=${(_stats?['daily_sessions_breakdown'] as Map?)?['total']}');
      print('[Dashboard] Breakdown completed=${(_stats?['daily_sessions_breakdown'] as Map?)?['completed']}');
    } catch (e, stackTrace) {
      print('Error loading admin stats: $e');
      print('Stack trace: $stackTrace');
      
      if (!mounted) return;
      // If admin stats endpoint doesn't exist or times out, calculate from other data
      try {
        await _calculateStatsFromData();
      } catch (calcError) {
        print('Error calculating stats from data: $calcError');
        if (mounted) {
          setState(() {
            _loading = false;
            _stats = {
              'daily_sessions': 0,
              'total_sessions': 0,
              'active_users': 0,
              'new_users_today': 0,
              'active_counsellors': 0,
              'inactive_counsellors': 0,
            };
          });
        }
      }
    }
  }

  Future<void> _calculateStatsFromData() async {
    try {
      // Use shorter timeouts for fallback calculations to prevent hanging
      final users = await _api.getAllUsers().timeout(
        const Duration(seconds: 5),
        onTimeout: () => <Map<String, dynamic>>[],
      );
      final counsellors = await _api.getAllCounsellors().timeout(
        const Duration(seconds: 5),
        onTimeout: () => <Map<String, dynamic>>[],
      );
      final sessions = await _api.getAllSessions().timeout(
        const Duration(seconds: 5),
        onTimeout: () => <Map<String, dynamic>>[],
      );
      
      // Calculate today's date
      final today = DateTime.now();
      final todayStart = DateTime(today.year, today.month, today.day);

      // Count total registered users (all users who created accounts)
      final totalRegisteredUsers = users.length;
      
      // Count currently online users (based on last_login within last 15 minutes)
      final now = DateTime.now();
      final onlineThreshold = now.subtract(const Duration(minutes: 15));
      final onlineUsers = users.where((u) {
        try {
          final lastLogin = u['last_login'];
          if (lastLogin == null) return false;
          final loginTime = DateTime.parse(lastLogin);
          return loginTime.isAfter(onlineThreshold);
        } catch (_) {
          return false;
        }
      }).length;

      // Count new users today
      final newUsersToday = users.where((u) {
        try {
          final dateJoined = u['date_joined'];
          if (dateJoined == null) return false;
          final joined = DateTime.parse(dateJoined);
          return joined.isAfter(todayStart);
        } catch (_) {
          return false;
        }
      }).length;

      // Count active counsellors
      final activeCounsellors = counsellors.where((c) => c['is_available'] == true && c['is_verified'] == true).length;
      final inactiveCounsellors = counsellors.length - activeCounsellors;

      // Debug: Print fallback stats
      print('Fallback Stats - Total Sessions: ${sessions.length}');
      print('Fallback Stats - Sessions list: ${sessions.map((s) => s['id']).toList()}');
      
      setState(() {
        _stats = {
          'daily_sessions': sessions.length,
          'total_sessions': sessions.length, // Use same value for both
          'active_users': totalRegisteredUsers, // Total registered users
          'online_users': onlineUsers, // Currently online users
          'new_users_today': newUsersToday,
          'active_counsellors': activeCounsellors,
          'inactive_counsellors': inactiveCounsellors,
          'total_users': totalRegisteredUsers,
          'daily_sessions_breakdown': {
            'total': sessions.length,
            'completed': sessions.where((s) => (s['session_status'] ?? s['status'] ?? '').toString().toLowerCase() == 'completed').length,
            'scheduled': sessions.where((s) => (s['session_status'] ?? s['status'] ?? '').toString().toLowerCase() == 'scheduled').length,
            'in_progress': sessions.where((s) => (s['session_status'] ?? s['status'] ?? '').toString().toLowerCase() == 'in_progress').length,
            'missed': sessions.where((s) => (s['session_status'] ?? s['status'] ?? '').toString().toLowerCase() == 'missed').length,
            'pending': 0,
            'cancelled': sessions.where((s) => (s['session_status'] ?? s['status'] ?? '').toString().toLowerCase() == 'cancelled').length,
          },
        };
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _loading = false;
        // Set default empty stats if all fails
        _stats = {
          'daily_sessions': 0,
          'total_sessions': 0,
          'active_users': 0,
          'online_users': 0,
          'new_users_today': 0,
          'active_counsellors': 0,
          'inactive_counsellors': 0,
          'total_users': 0,
        };
      });
    }
  }

  String _formatNumber(dynamic value) {
    if (value == null) return '0';
    final num = value is int ? value : (value is double ? value.toInt() : 0);
    if (num >= 1000) {
      return '${(num / 1000).toStringAsFixed(1)}k';
    }
    return num.toString();
  }

  Widget _buildSessionsCard(Map<String, dynamic> stats, GoRouter router) {
    final breakdown = stats['daily_sessions_breakdown'] as Map<String, dynamic>?;
    // Debug: Log what we're receiving
    print('[Dashboard _buildSessionsCard] stats keys: ${stats.keys}');
    print('[Dashboard _buildSessionsCard] breakdown: $breakdown');
    print('[Dashboard _buildSessionsCard] breakdown total: ${breakdown?['total']}');
    print('[Dashboard _buildSessionsCard] breakdown completed: ${breakdown?['completed']}');
    // Get breakdown total from API (source of truth - total of all sessions in database)
    
    // CRITICAL: Parse counts properly to handle all types (int, double, String, null)
    int parseCount(dynamic value) {
      if (value == null) return 0;
      if (value is int) return value;
      if (value is double) return value.toInt();
      if (value is String) {
        final parsed = int.tryParse(value);
        return parsed ?? 0;
      }
      if (value is num) return value.toInt();
      return 0;
    }
    
    final completed = parseCount(breakdown?['completed']);
    final missed = parseCount(breakdown?['missed']);
    final scheduled = parseCount(breakdown?['scheduled']);
    final inProgress = parseCount(breakdown?['in_progress']);
    final inactive = parseCount(breakdown?['inactive']); // Inactive chats
    final pending = parseCount(breakdown?['pending']);  // Pending sessions (scheduled with future start_time)
    final cancelled = parseCount(breakdown?['cancelled']);  // Cancelled and no_show sessions
    final queued = parseCount(breakdown?['queued']); // Queued chats waiting for counsellor/doctor
    
    // Calculate the sum of all breakdown categories to ensure consistency
    // Total should include ALL statuses: completed + scheduled + in_progress + inactive + pending + missed + cancelled + queued
    // Note: The total from backend should equal this sum
    final breakdownSum = completed + scheduled + inProgress + inactive + pending + missed + cancelled + queued;
    
    // CRITICAL: Get breakdown total from API (source of truth - total of all sessions in DB)
    // The breakdown total should equal: completed + scheduled + in_progress + inactive + pending + missed + cancelled + queued
    final breakdownTotal = breakdown?['total'] as int?;
    
    // CRITICAL: Use total_sessions as primary source (same as sessions page)
    // This ensures dashboard and menu bar sessions show the same count
    // Priority: total_sessions (from DB) > breakdown total > calculated sum
    final totalSessionsFromStats = stats['total_sessions'] as int?;
    final sessionsFromStats = stats['sessions'] as int?;
    final total = totalSessionsFromStats ?? sessionsFromStats ?? breakdownTotal ?? breakdownSum;
    
    // Debug: Log which value is being used
    print('[Dashboard _buildSessionsCard] Total calculation: totalSessionsFromStats=$totalSessionsFromStats, sessionsFromStats=$sessionsFromStats, breakdownTotal=$breakdownTotal, breakdownSum=$breakdownSum, finalTotal=$total');
    
    // Debug: Log if there's a mismatch between breakdown total and calculated sum
    if (breakdownTotal != null && breakdownTotal != breakdownSum) {
      print('[Dashboard Sessions] WARNING: Breakdown total ($breakdownTotal) != Calculated sum ($breakdownSum)');
      print('  Status counts: completed=$completed, scheduled=$scheduled, inProgress=$inProgress');
      print('  inactive=$inactive, pending=$pending, missed=$missed, cancelled=$cancelled, queued=$queued');
    }
    
    // Debug logging
    print('Sessions Card - Breakdown total from API: $breakdownTotal, Calculated sum: $breakdownSum, Final total: $total');
    
    // Debug: Log parsed values
    print('Sessions Card - Parsed values: completed=$completed, scheduled=$scheduled, inProgress=$inProgress, inactive=$inactive');
    print('  pending=$pending, missed=$missed, cancelled=$cancelled');
    print('  Breakdown sum: $breakdownSum, Breakdown total from API: $breakdownTotal, Final total: $total');
    
    return Card(
      child: InkWell(
        onTap: () => router.go('/metrics/daily-sessions'),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _formatNumber(total),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.green.shade100,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                '✓ ${breakdown?['completed'] ?? completed ?? 0}',
                                style: TextStyle(fontSize: 11, color: Colors.green.shade700),
                              ),
                            ),
                            if (breakdown != null) ...[
                              if (scheduled > 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.orange.shade100,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    '📅 $scheduled',
                                    style: TextStyle(fontSize: 11, color: Colors.orange.shade700),
                                  ),
                                ),
                              if (inProgress > 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.blue.shade100,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    '▶ $inProgress',
                                    style: TextStyle(fontSize: 11, color: Colors.blue.shade700),
                                  ),
                                ),
                              if (missed > 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.red.shade100,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    '✗ $missed',
                                    style: TextStyle(fontSize: 11, color: Colors.red.shade700),
                                  ),
                                ),
                              if (pending > 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.purple.shade100,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    '⏳ $pending',
                                    style: TextStyle(fontSize: 11, color: Colors.purple.shade700),
                                  ),
                                ),
                              if (cancelled > 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade300,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    '🚫 $cancelled',
                                    style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
                                  ),
                                ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.trending_up, color: Theme.of(context).colorScheme.primary, size: 24),
                ],
              ),
              const Text(
                'Sessions',
                style: TextStyle(fontSize: 13, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final router = GoRouter.of(context);

    // Show cached data immediately if available, even while loading
    // Debug: Log current state
    print('[Dashboard build] _stats is null: ${_stats == null}');
    if (_stats != null) {
      print('[Dashboard build] _stats has keys: ${_stats!.keys}');
      print('[Dashboard build] _stats sessions: ${_stats!['sessions']}, total_sessions: ${_stats!['total_sessions']}');
      print('[Dashboard build] _stats breakdown: ${_stats!['daily_sessions_breakdown']}');
    }
    final stats = _stats ?? {
      'daily_sessions': 0,
      'total_sessions': 0,
      'active_users': 0,
      'new_users_today': 0,
      'active_counsellors': 0,
      'inactive_counsellors': 0,
      'daily_sessions_breakdown': {
        'total': 0,
        'completed': 0,
        'scheduled': 0,
        'in_progress': 0,
        'inactive': 0,
        'pending': 0,
        'missed': 0,
        'cancelled': 0,
        'queued': 0,
      },
    };

    // Only show full loading screen on initial load with no cached data
    if (_loading && _stats == null) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Loading dashboard...'),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadStats,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Overview Metrics', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey)),
                Row(
                  children: [
                    if (_loading)
                      const Padding(
                        padding: EdgeInsets.only(right: 8),
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    TextButton.icon(
                      icon: const Icon(Icons.refresh),
                      label: const Text('Refresh'),
                      onPressed: _loading ? null : _loadStats,
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
          ResponsiveGrid(
            aspectRatio: 2.0,
            children: [
              _buildSessionsCard(stats, router),
              OverviewCard(
                title: 'Total Revenue',
                value: '₹ ${_formatNumber(stats['total_revenue'] ?? 0)}',
                icon: Icons.account_balance_wallet,
                onTap: () => router.go('/metrics/total-revenue'),
              ),
              OverviewCard(
                title: 'Counsellor Rev',
                value: '₹ ${_formatNumber(stats['counsellor_revenue'] ?? 0)}',
                icon: Icons.psychology,
                onTap: () => router.go('/metrics/revenue-from-counsellors'),
              ),
              OverviewCard(
                title: 'Rev per Doctor',
                value: '₹ ${_formatNumber(stats['doctor_revenue'] ?? 0)}',
                icon: Icons.local_hospital,
                onTap: () => router.go('/metrics/revenue-per-doctor'),
              ),
              OverviewCard(
                title: 'Active Users',
                value: _formatNumber(stats['active_users'] ?? stats['total_users']),
                icon: Icons.people,
                onTap: () => router.go('/metrics/active-users'),
              ),
              OverviewCard(
                title: 'New Users',
                value: _formatNumber(stats['new_users_today']),
                icon: Icons.person_add,
                onTap: () => router.go('/metrics/new-users-today'),
              ),
              OverviewCard(
                title: 'Active Couns.',
                value: _formatNumber(stats['active_counsellors']),
                icon: Icons.psychology_alt,
                onTap: () => router.go('/metrics/active-counsellors'),
              ),
              OverviewCard(
                title: 'Inactive Couns.',
                value: _formatNumber(stats['inactive_counsellors']),
                icon: Icons.psychology,
                color: Colors.orange,
                onTap: () => router.go('/metrics/inactive-counsellors'),
              ),
              // Keep doctors hardcoded since doctor app not added yet
              OverviewCard(
                title: 'Active Docs',
                value: '10',
                icon: Icons.local_hospital,
                onTap: () => router.go('/metrics/active-doctors'),
              ),
              OverviewCard(
                title: 'Inactive Docs',
                value: '2',
                icon: Icons.local_hospital_outlined,
                color: Colors.orange,
                onTap: () => router.go('/metrics/inactive-doctors'),
              ),
            ],
          ),
          const SizedBox(height: 32),
          const Text('Analytics', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey)),
          const SizedBox(height: 16),
          LayoutBuilder(builder: (context, constraints) {
            final isWide = constraints.maxWidth > 900;
            return Flex(
              direction: isWide ? Axis.horizontal : Axis.vertical,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: isWide ? 1 : 0, child: GestureDetector(onTap: () => router.go('/bar-chart'), child: const ChartCard(title: 'Weekly Report', icon: Icons.bar_chart))),
                if(isWide) const SizedBox(width: 16) else const SizedBox(height: 16),
                Expanded(flex: isWide ? 1 : 0, child: GestureDetector(onTap: () => router.go('/line-chart'), child: const ChartCard(title: 'Date & Time', icon: Icons.timeline))),
                if(isWide) const SizedBox(width: 16) else const SizedBox(height: 16),
                Expanded(flex: isWide ? 1 : 0, child: GestureDetector(onTap: () => router.go('/pie-chart'), child: const ChartCard(title: 'Revenue Split', icon: Icons.pie_chart))),
              ],
            );
          }),
        ],
        ),
      ),
    );
  }
}

