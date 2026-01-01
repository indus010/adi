import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:common/api/api_client.dart';
import '../widgets/base_scaffold.dart';
import '../utils/responsive.dart';
import '../widgets/overview_card.dart';

class ActiveDoctorsMetricsScreen extends StatelessWidget {
  const ActiveDoctorsMetricsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    // Keep doctors hardcoded since doctor app not added yet
    final doctors = List.generate(4, (i) => 'Doctor ${i+1} • Psychiatrist • Online');
    return BaseScaffold(
      title: 'Active Doctors',
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: ResponsiveGrid(
              children: const [
                OverviewCard(title: 'Total', value: '4', icon: Icons.people),
                OverviewCard(title: 'Sessions', value: '15', icon: Icons.video_chat),
              ],
            ),
          ),
          Expanded(
            child: ResponsiveListView(
              itemCount: doctors.length,
              itemBuilder: (_, i) => Card(child: ListTile(leading: const Icon(Icons.local_hospital), title: Text(doctors[i]))),
            ),
          ),
        ],
      ),
    );
  }
}

class InactiveDoctorsMetricsScreen extends StatelessWidget {
  const InactiveDoctorsMetricsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final doctors = ['Dr. Sanjay (Leave)', 'Dr. Rohit (Docs)', 'Dr. Kavita (Slots)'];
    return BaseScaffold(
      title: 'Inactive Doctors',
      body: Column(
        children: [
          const Padding(padding: EdgeInsets.all(16), child: OverviewCard(title: 'Total Inactive', value: '3', icon: Icons.warning, color: Colors.orange)),
          Expanded(
            child: ResponsiveListView(
              itemCount: doctors.length,
              itemBuilder: (_, i) => Card(child: ListTile(leading: const Icon(Icons.pause), title: Text(doctors[i]))),
            ),
          ),
        ],
      ),
    );
  }
}

class ActiveCounsellorsMetricsScreen extends StatefulWidget {
  const ActiveCounsellorsMetricsScreen({super.key});

  @override
  State<ActiveCounsellorsMetricsScreen> createState() => _ActiveCounsellorsMetricsScreenState();
}

class _ActiveCounsellorsMetricsScreenState extends State<ActiveCounsellorsMetricsScreen> {
  final ApiClient _api = ApiClient();
  bool _loading = true;
  List<Map<String, dynamic>> _counsellors = [];

  @override
  void initState() {
    super.initState();
    _loadCounsellors();
  }

  Future<void> _loadCounsellors() async {
    setState(() {
      _loading = true;
    });

    try {
      final allCounsellors = await _api.getAllCounsellors().timeout(
        const Duration(seconds: 8),
        onTimeout: () => throw TimeoutException('Counsellors loading timed out'),
      );
      final active = allCounsellors.where((c) => c['is_available'] == true && c['is_verified'] == true).toList();
      setState(() {
        _counsellors = active;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return BaseScaffold(
      title: 'Active Counsellors',
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: ResponsiveGrid(children: [
                    OverviewCard(title: 'Total', value: _counsellors.length.toString(), icon: Icons.people),
                    const OverviewCard(title: 'Sessions', value: 'N/A', icon: Icons.chat),
                  ]),
                ),
                Expanded(
                  child: _counsellors.isEmpty
                      ? const Center(child: Text('No active counsellors found'))
                      : ResponsiveListView(
                          itemCount: _counsellors.length,
                          itemBuilder: (_, i) {
                            final c = _counsellors[i];
                            final user = c['user'] ?? {};
                            final name = user['full_name'] ?? user['username'] ?? 'Unknown';
                            return Card(child: ListTile(leading: const Icon(Icons.psychology), title: Text(name)));
                          },
                        ),
                ),
              ],
            ),
    );
  }
}

class InactiveCounsellorsMetricsScreen extends StatefulWidget {
  const InactiveCounsellorsMetricsScreen({super.key});

  @override
  State<InactiveCounsellorsMetricsScreen> createState() => _InactiveCounsellorsMetricsScreenState();
}

class _InactiveCounsellorsMetricsScreenState extends State<InactiveCounsellorsMetricsScreen> {
  final ApiClient _api = ApiClient();
  bool _loading = true;
  List<Map<String, dynamic>> _counsellors = [];

  @override
  void initState() {
    super.initState();
    _loadCounsellors();
  }

  Future<void> _loadCounsellors() async {
    setState(() {
      _loading = true;
    });

    try {
      final allCounsellors = await _api.getAllCounsellors();
      final inactive = allCounsellors.where((c) => c['is_available'] == false || c['is_verified'] == false).toList();
      setState(() {
        _counsellors = inactive;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return BaseScaffold(
      title: 'Inactive Counsellors',
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _counsellors.isEmpty
              ? const Center(child: Text('No inactive counsellors found'))
              : ResponsiveListView(
                  itemCount: _counsellors.length,
                  itemBuilder: (_, i) {
                    final c = _counsellors[i];
                    final user = c['user'] ?? {};
                    final name = user['full_name'] ?? user['username'] ?? 'Unknown';
                    return Card(child: ListTile(leading: const Icon(Icons.warning, color: Colors.orange), title: Text(name)));
                  },
                ),
    );
  }
}

class DailySessionsMetricsScreen extends StatefulWidget {
  const DailySessionsMetricsScreen({super.key});

  @override
  State<DailySessionsMetricsScreen> createState() => _DailySessionsMetricsScreenState();
}

class _DailySessionsMetricsScreenState extends State<DailySessionsMetricsScreen> {
  final ApiClient _api = ApiClient();
  bool _loading = true;
  bool _initialLoad = true;
  Map<String, dynamic>? _stats;
  String? _errorMessage;

  Timer? _refreshTimer;
  
  @override
  void initState() {
    super.initState();
    _loadData();
    _startAutoRefresh();
  }
  
  void _startAutoRefresh() {
    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (mounted) {
        _loadData();
      }
    });
  }
  
  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadData({bool silent = false}) async {
    if (!mounted) return;
    
    setState(() {
      if (!silent || _initialLoad) {
        _loading = true;
      }
      _errorMessage = null;
    });

    try {
      final stats = await _api.getAdminStats().timeout(
        const Duration(seconds: 8),
        onTimeout: () {
          throw TimeoutException('Request timed out after 8 seconds');
        },
      );
      
      if (!mounted) return;
      
      // Debug: Log the received stats to verify counts
      final breakdown = stats['daily_sessions_breakdown'] as Map<String, dynamic>?;
      print('[DailySessionsMetrics] Stats received:');
      print('  Total: ${stats['sessions'] ?? stats['total_sessions'] ?? breakdown?['total']}');
      print('  Completed: ${breakdown?['completed']} (type: ${breakdown?['completed']?.runtimeType})');
      print('  Scheduled: ${breakdown?['scheduled']}');
      print('  In Progress: ${breakdown?['in_progress']}');
      print('  Inactive: ${breakdown?['inactive']}');
      print('  Pending: ${breakdown?['pending']} (type: ${breakdown?['pending']?.runtimeType})');
      print('  Missed: ${breakdown?['missed']}');
      print('  Cancelled: ${breakdown?['cancelled']} (type: ${breakdown?['cancelled']?.runtimeType})');
      print('  Queued: ${breakdown?['queued']}');
      print('  Full breakdown: $breakdown');
      
      // CRITICAL: Verify that completed is not null or 0 when it should have a value
      if (breakdown?['completed'] == null) {
        print('  ⚠️ WARNING: completed is NULL in breakdown!');
      } else if (breakdown?['completed'] == 0) {
        print('  ⚠️ WARNING: completed is 0 - verify database has completed sessions');
      }
      
      // CRITICAL: Force UI update by calling setState
      // This ensures the page updates immediately when new data arrives
      if (mounted) {
        setState(() {
          _stats = stats;  // Update stats - this triggers UI rebuild
          _loading = false;
          _initialLoad = false;
          _errorMessage = null;
        });
        print('[DailySessionsMetrics] UI updated with new stats');
        print('[DailySessionsMetrics] _stats now contains: sessions=${_stats?['sessions']}, total_sessions=${_stats?['total_sessions']}');
        print('[DailySessionsMetrics] breakdown total=${(_stats?['daily_sessions_breakdown'] as Map?)?['total']}');
        print('[DailySessionsMetrics] breakdown completed=${(_stats?['daily_sessions_breakdown'] as Map?)?['completed']}');
      }
    } catch (e, stackTrace) {
      print('Error loading daily sessions data: $e');
      print('Stack trace: $stackTrace');
      if (!mounted) return;
      
      setState(() {
        _loading = false;
        _initialLoad = false;
        if (!silent) {
          _errorMessage = 'Failed to load sessions: ${e.toString()}';
        }
        _stats = _stats ?? {};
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

  @override
  Widget build(BuildContext context) {
    final breakdown = _stats?['daily_sessions_breakdown'] as Map<String, dynamic>?;
    
    // Get breakdown total from API (source of truth - total of all sessions in database)
    final breakdownTotal = breakdown?['total'] as int?;
    
    // CRITICAL: Ensure we read the breakdown values correctly and convert to int
    // Handle multiple possible types: int, double, String, null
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
    final scheduled = parseCount(breakdown?['scheduled']);
    final inProgress = parseCount(breakdown?['in_progress']);
    final inactive = parseCount(breakdown?['inactive']); // Inactive chats
    final pending = parseCount(breakdown?['pending']);
    final missed = parseCount(breakdown?['missed']);
    final cancelled = parseCount(breakdown?['cancelled']);
    final queued = parseCount(breakdown?['queued']); // Queued chats waiting for counsellor/doctor
    
    // Calculate the sum of all breakdown categories to ensure consistency
    // Total should include ALL statuses: completed + scheduled + in_progress + inactive + pending + missed + cancelled + queued
    // Note: queued is a separate status from scheduled (queued chats are waiting, scheduled sessions have a future start_time)
    final breakdownSum = completed + scheduled + inProgress + inactive + pending + missed + cancelled + queued;
    
    // CRITICAL: For the overview total, ALWAYS use breakdown total from API (source of truth)
    // This is the actual total count from the database (all sessions: UpcomingSession + Chat + Call)
    // The breakdown total should equal: completed + scheduled + in_progress + inactive + pending + missed + cancelled + queued
    // Fallback to calculated sum if breakdown total is missing
    final total = breakdownTotal ?? breakdownSum;
    
    // Debug: Log if there's a mismatch between breakdown total and calculated sum
    if (breakdownTotal != null && breakdownTotal != breakdownSum) {
      print('[Metrics Sessions] WARNING: Breakdown total ($breakdownTotal) != Calculated sum ($breakdownSum)');
      print('  Status counts: completed=$completed, scheduled=$scheduled, inProgress=$inProgress');
      print('  inactive=$inactive, pending=$pending, missed=$missed, cancelled=$cancelled, queued=$queued');
    }
    
    // Debug: Log the parsed values
    print('[DailySessionsMetrics] Parsed breakdown values:');
    print('  Raw completed value: ${breakdown?['completed']} (type: ${breakdown?['completed']?.runtimeType})');
    print('  Parsed completed=$completed, scheduled=$scheduled, inProgress=$inProgress, inactive=$inactive');
    print('  pending=$pending, missed=$missed, cancelled=$cancelled, queued=$queued');
    print('  Breakdown sum (all statuses): $breakdownSum, Breakdown total from API: $breakdownTotal');
    print('  Final total used: $total');
    
    // Debug: Log current state before building
    print('[DailySessionsMetrics build] _stats is null: ${_stats == null}');
    if (_stats != null) {
      print('[DailySessionsMetrics build] _stats has keys: ${_stats!.keys}');
      print('[DailySessionsMetrics build] _stats sessions: ${_stats!['sessions']}, total_sessions: ${_stats!['total_sessions']}');
      print('[DailySessionsMetrics build] _stats breakdown: ${_stats!['daily_sessions_breakdown']}');
    }
    
    return BaseScaffold(
      title: 'Sessions',
      body: _loading && _stats == null
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null && _stats == null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, size: 64, color: Colors.red),
                      const SizedBox(height: 16),
                      Text(
                        _errorMessage!,
                        style: const TextStyle(color: Colors.red),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadData,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Overview Metrics',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey),
                      ),
                      const SizedBox(height: 16),
                      Card(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (context) => FilteredSessionsListScreen(status: null),
                              ),
                            );
                          },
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
                                              // Show completed count
                                              if (completed > 0)
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color: Colors.green.shade100,
                                                    borderRadius: BorderRadius.circular(4),
                                                  ),
                                                  child: Text(
                                                    '✓ $completed',
                                                    style: TextStyle(fontSize: 11, color: Colors.green.shade700),
                                                  ),
                                                ),
                                              // Show pending count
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
                                              // Show missed count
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
                                              // Show scheduled count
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
                                              // Show queued count
                                              if (queued > 0)
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color: Colors.blue.shade100,
                                                    borderRadius: BorderRadius.circular(4),
                                                  ),
                                                  child: Text(
                                                    '📋 $queued',
                                                    style: TextStyle(fontSize: 11, color: Colors.blue.shade700),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    Icon(Icons.trending_up, color: Theme.of(context).colorScheme.primary, size: 24),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Sessions',
                                  style: TextStyle(fontSize: 13, color: Colors.grey),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'Daily Sessions Breakdown',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey),
                      ),
                      const SizedBox(height: 16),
                      if (breakdown != null)
                        ResponsiveGrid(
                          aspectRatio: 2.2,
                          children: [
                            OverviewCard(
                              title: 'Total',
                              value: '$total',
                              icon: Icons.event,
                              color: Colors.blue,
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (context) => FilteredSessionsListScreen(status: null),
                                  ),
                                );
                              },
                            ),
                            OverviewCard(
                              title: 'Completed',
                              value: '$completed',
                              icon: Icons.check_circle,
                              color: Colors.green,
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (context) => FilteredSessionsListScreen(status: 'completed'),
                                  ),
                                );
                              },
                            ),
                            OverviewCard(
                              title: 'Scheduled',
                              value: '$scheduled',
                              icon: Icons.schedule,
                              color: Colors.orange,
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (context) => FilteredSessionsListScreen(status: 'scheduled'),
                                  ),
                                );
                              },
                            ),
                            OverviewCard(
                              title: 'In Progress',
                              value: '$inProgress',
                              icon: Icons.play_circle,
                              color: Colors.blue,
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (context) => FilteredSessionsListScreen(status: 'in_progress'),
                                  ),
                                );
                              },
                            ),
                            OverviewCard(
                              title: 'Missed',
                              value: '$missed',
                              icon: Icons.cancel,
                              color: Colors.red,
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (context) => FilteredSessionsListScreen(status: 'missed'),
                                  ),
                                );
                              },
                            ),
                            OverviewCard(
                              title: 'Cancelled',
                              value: '$cancelled',
                              icon: Icons.block,
                              color: Colors.grey,
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (context) => FilteredSessionsListScreen(status: 'cancelled'),
                                  ),
                                );
                              },
                            ),
                            OverviewCard(
                              title: 'Pending',
                              value: '$pending',
                              icon: Icons.pending_actions,
                              color: Colors.purple,
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (context) => FilteredSessionsListScreen(status: 'pending'),
                                  ),
                                );
                              },
                            ),
                            OverviewCard(
                              title: 'Daily Sessions',
                              value: '$total',
                              icon: Icons.today,
                              color: Colors.teal,
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (context) => FilteredSessionsListScreen(status: null),
                                  ),
                                );
                              },
                            ),
                          ],
                        )
                      else
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(32.0),
                            child: Text('No daily sessions data available'),
                          ),
                        ),
                    ],
                  ),
                ),
    );
  }

}

class TotalSessionsMetricsScreen extends StatefulWidget {
  const TotalSessionsMetricsScreen({super.key});

  @override
  State<TotalSessionsMetricsScreen> createState() => _TotalSessionsMetricsScreenState();
}

class _TotalSessionsMetricsScreenState extends State<TotalSessionsMetricsScreen> {
  final ApiClient _api = ApiClient();
  bool _loading = true;
  List<Map<String, dynamic>> _sessions = [];

  @override
  void initState() {
    super.initState();
    _loadSessions();
  }

  Future<void> _loadSessions() async {
    setState(() {
      _loading = true;
    });

    try {
      final sessions = await _api.getAllSessions();
      setState(() {
        _sessions = sessions;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final completed = _sessions.where((s) => (s['status'] ?? '').toString().toLowerCase() == 'completed').length;
    final cancelled = _sessions.where((s) => (s['status'] ?? '').toString().toLowerCase() == 'cancelled').length;
    final total = _sessions.length;

    final stats = [
      'Total: $total',
      'Completed: $completed',
      'Cancelled: $cancelled',
    ];

    return BaseScaffold(
      title: 'Total Sessions',
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ResponsiveListView(
              itemCount: stats.length,
              itemBuilder: (_, i) => Card(child: ListTile(title: Text(stats[i]))),
            ),
    );
  }
}

class TotalRevenueMetricsScreen extends StatefulWidget {
  const TotalRevenueMetricsScreen({super.key});

  @override
  State<TotalRevenueMetricsScreen> createState() => _TotalRevenueMetricsScreenState();
}

class _TotalRevenueMetricsScreenState extends State<TotalRevenueMetricsScreen> {
  final ApiClient _api = ApiClient();
  bool _loading = true;
  Map<String, dynamic>? _revenue;

  @override
  void initState() {
    super.initState();
    _loadRevenue();
  }

  Future<void> _loadRevenue() async {
    setState(() {
      _loading = true;
    });

    try {
      final financeData = await _api.getAdminFinanceReports();
      setState(() {
        _revenue = financeData;
        _loading = false;
      });
    } catch (e) {
      // Calculate from sessions if endpoint doesn't exist
      await _calculateRevenueFromSessions();
    }
  }

  Future<void> _calculateRevenueFromSessions() async {
    try {
      final sessions = await _api.getAllSessions();
      double total = 0;
      double doctor = 0;
      double counsellor = 0;
      double fees = 0;

      for (final session in sessions) {
        final costValue = session['cost'] ?? session['price'] ?? 0.0;
        final revenue = costValue is num ? costValue.toDouble() : (costValue is String ? double.tryParse(costValue) ?? 0.0 : 0.0);
        total += revenue;

        if (session['counsellor'] != null) {
          counsellor += revenue * 0.3;
        } else if (session['doctor'] != null) {
          doctor += revenue * 0.6;
        }
        fees += revenue * 0.1;
      }

      setState(() {
        _revenue = {
          'total': total,
          'doctor': doctor,
          'counsellor': counsellor,
          'fees': fees,
        };
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _loading = false;
      });
    }
  }

  String _formatCurrency(dynamic value) {
    if (value == null) return '0';
    final numValue = value is num ? value.toDouble() : (value is String ? double.tryParse(value) ?? 0.0 : 0.0);
    if (numValue >= 100000) {
      return '${(numValue / 100000).toStringAsFixed(1)}L';
    } else if (numValue >= 1000) {
      return '${(numValue / 1000).toStringAsFixed(1)}k';
    }
    return numValue.toStringAsFixed(0);
  }

  @override
  Widget build(BuildContext context) {
    final revenue = _revenue ?? {};
    final stats = [
      'Total: ${_formatCurrency(revenue['total'] ?? 0)}',
      'Doc: ${_formatCurrency(revenue['doctor'] ?? 0)}',
      'Couns: ${_formatCurrency(revenue['counsellor'] ?? 0)}',
      'Fee: ${_formatCurrency(revenue['fees'] ?? 0)}',
    ];

    return BaseScaffold(
      title: 'Total Revenue',
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ResponsiveListView(
              itemCount: stats.length,
              itemBuilder: (_, i) => Card(child: ListTile(title: Text(stats[i]), leading: const Icon(Icons.attach_money, color: Colors.green))),
            ),
    );
  }
}

class RevenueFromCounsellorsMetricsScreen extends StatefulWidget {
  const RevenueFromCounsellorsMetricsScreen({super.key});

  @override
  State<RevenueFromCounsellorsMetricsScreen> createState() => _RevenueFromCounsellorsMetricsScreenState();
}

class _RevenueFromCounsellorsMetricsScreenState extends State<RevenueFromCounsellorsMetricsScreen> {
  final ApiClient _api = ApiClient();
  bool _loading = true;
  List<Map<String, dynamic>> _revenue = [];

  @override
  void initState() {
    super.initState();
    _loadRevenue();
  }

  Future<void> _loadRevenue() async {
    setState(() {
      _loading = true;
    });

    try {
      final sessions = await _api.getAllSessions();
      final counsellors = await _api.getAllCounsellors();
      
      // Calculate revenue per counsellor
      final Map<int, double> counsellorRevenue = {};
      
      for (final session in sessions) {
        final counsellorId = session['counsellor']?['id'] ?? session['counsellor_id'];
        if (counsellorId != null) {
          final costValue = session['cost'] ?? session['price'] ?? 0.0;
          final revenue = costValue is num ? costValue.toDouble() : (costValue is String ? double.tryParse(costValue) ?? 0.0 : 0.0);
          counsellorRevenue[counsellorId] = (counsellorRevenue[counsellorId] ?? 0) + (revenue * 0.3);
        }
      }

      final revenueList = counsellors.map((c) {
        final userId = c['user']?['id'] ?? c['id'];
        final revenue = counsellorRevenue[userId] ?? 0.0;
        final user = c['user'] ?? {};
        final name = user['full_name'] ?? user['username'] ?? 'Unknown';
        return {
          'name': name,
          'revenue': revenue,
        };
      }).where((r) => r['revenue'] > 0).toList();
      
      revenueList.sort((a, b) => (b['revenue'] as num).compareTo(a['revenue'] as num));

      setState(() {
        _revenue = revenueList;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _loading = false;
      });
    }
  }

  String _formatCurrency(dynamic value) {
    if (value == null) return '0';
    final numValue = value is num ? value.toDouble() : (value is String ? double.tryParse(value) ?? 0.0 : 0.0);
    if (numValue >= 1000) {
      return '${(numValue / 1000).toStringAsFixed(1)}k';
    }
    return numValue.toStringAsFixed(0);
  }

  @override
  Widget build(BuildContext context) {
    return BaseScaffold(
      title: 'Counsellor Revenue',
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _revenue.isEmpty
              ? const Center(child: Text('No revenue data available'))
              : ResponsiveListView(
                  itemCount: _revenue.length,
                  itemBuilder: (_, i) {
                    final r = _revenue[i];
                    return Card(child: ListTile(title: Text('${r['name']}: ${_formatCurrency(r['revenue'])}')));
                  },
                ),
    );
  }
}

class RevenuePerDoctorMetricsScreen extends StatelessWidget {
  const RevenuePerDoctorMetricsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    // Keep doctors hardcoded since doctor app not added yet
    final d = ['Arjun: 18.5k', 'Meera: 14k', 'Nisha: 11.8k', 'Sanjay: 9.6k'];
    return BaseScaffold(
      title: 'Doctor Revenue',
      body: ResponsiveListView(
        itemCount: d.length,
        itemBuilder: (_, i) => Card(child: ListTile(title: Text(d[i]))),
      ),
    );
  }
}

class ActiveUsersMetricsScreen extends StatefulWidget {
  const ActiveUsersMetricsScreen({super.key});

  @override
  State<ActiveUsersMetricsScreen> createState() => _ActiveUsersMetricsScreenState();
}

class _ActiveUsersMetricsScreenState extends State<ActiveUsersMetricsScreen> {
  final ApiClient _api = ApiClient();
  bool _loading = true;
  List<Map<String, dynamic>> _users = [];
  String _filter = 'all'; // 'all', 'online', 'offline'

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    setState(() {
      _loading = true;
    });

    try {
      // Get ALL registered users (not just those with sessions)
      final allUsers = await _api.getAllUsers();
      
      setState(() {
        _users = allUsers;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _loading = false;
      });
    }
  }

  List<Map<String, dynamic>> _getFilteredUsers() {
    switch (_filter) {
      case 'online':
        return _users.where((u) => u['is_online'] == true).toList();
      case 'offline':
        return _users.where((u) => u['is_online'] != true).toList();
      default:
        return _users;
    }
  }

  int _getOnlineCount() {
    return _users.where((u) => u['is_online'] == true).length;
  }

  String _formatLastLogin(String? lastLogin) {
    if (lastLogin == null) return 'Never';
    try {
      final loginTime = DateTime.parse(lastLogin);
      final now = DateTime.now();
      final difference = now.difference(loginTime);
      
      if (difference.inMinutes < 1) {
        return 'Just now';
      } else if (difference.inMinutes < 60) {
        return '${difference.inMinutes}m ago';
      } else if (difference.inHours < 24) {
        return '${difference.inHours}h ago';
      } else if (difference.inDays < 7) {
        return '${difference.inDays}d ago';
      } else {
        return '${(difference.inDays / 7).floor()}w ago';
      }
    } catch (_) {
      return 'Unknown';
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredUsers = _getFilteredUsers();
    final totalUsers = _users.length;
    final onlineUsers = _getOnlineCount();
    final offlineUsers = totalUsers - onlineUsers;

    return BaseScaffold(
      title: 'Active Users',
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 8.0),
          child: FilledButton.icon(
            onPressed: _loadUsers,
            icon: const Icon(Icons.refresh),
            label: const Text("Refresh"),
          ),
        ),
      ],
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Stats Cards
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: ResponsiveGrid(
                    children: [
                      OverviewCard(
                        title: 'Total Users',
                        value: totalUsers.toString(),
                        icon: Icons.people,
                      ),
                      OverviewCard(
                        title: 'Online Now',
                        value: onlineUsers.toString(),
                        icon: Icons.circle,
                        color: Colors.green,
                      ),
                      OverviewCard(
                        title: 'Offline',
                        value: offlineUsers.toString(),
                        icon: Icons.circle_outlined,
                        color: Colors.grey,
                      ),
                    ],
                  ),
                ),
                
                // Filter Buttons
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: SegmentedButton<String>(
                          segments: const [
                            ButtonSegment(value: 'all', label: Text('All')),
                            ButtonSegment(value: 'online', label: Text('Online')),
                            ButtonSegment(value: 'offline', label: Text('Offline')),
                          ],
                          selected: {_filter},
                          onSelectionChanged: (Set<String> newSelection) {
                            setState(() {
                              _filter = newSelection.first;
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                
                // Users List
                Expanded(
                  child: filteredUsers.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.people_outline, size: 64, color: Colors.grey.shade400),
                              const SizedBox(height: 16),
                              Text(
                                _filter == 'all'
                                    ? 'No users found'
                                    : _filter == 'online'
                                        ? 'No users online'
                                        : 'No users offline',
                                style: TextStyle(color: Colors.grey.shade600),
                              ),
                            ],
                          ),
                        )
                      : ResponsiveListView(
                          itemCount: filteredUsers.length,
                          itemBuilder: (_, i) {
                            final user = filteredUsers[i];
                            final name = user['full_name'] ?? user['username'] ?? 'Unknown';
                            final email = user['email'] ?? '';
                            final isOnline = user['is_online'] == true;
                            final isActive = user['is_active'] == true;
                            final lastLogin = _formatLastLogin(user['last_login']);
                            
                            return Card(
                              child: ListTile(
                                leading: Stack(
                                  children: [
                                    CircleAvatar(
                                      backgroundColor: isOnline
                                          ? Colors.green.shade100
                                          : Colors.grey.shade200,
                                      child: Icon(
                                        Icons.person,
                                        color: isOnline
                                            ? Colors.green.shade700
                                            : Colors.grey.shade600,
                                      ),
                                    ),
                                    if (isOnline)
                                      Positioned(
                                        right: 0,
                                        bottom: 0,
                                        child: Container(
                                          width: 14,
                                          height: 14,
                                          decoration: BoxDecoration(
                                            color: Colors.green,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Colors.white,
                                              width: 2,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                title: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        name,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w500,
                                          decoration: isActive
                                              ? null
                                              : TextDecoration.lineThrough,
                                        ),
                                      ),
                                    ),
                                    if (!isActive)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.red.shade50,
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          'Inactive',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.red.shade700,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(email),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Icon(
                                          isOnline ? Icons.circle : Icons.circle_outlined,
                                          size: 12,
                                          color: isOnline ? Colors.green : Colors.grey,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          isOnline ? 'Online' : 'Last seen: $lastLogin',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: isOnline
                                                ? Colors.green.shade700
                                                : Colors.grey.shade600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                isThreeLine: true,
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}

class NewUsersTodayMetricsScreen extends StatefulWidget {
  const NewUsersTodayMetricsScreen({super.key});

  @override
  State<NewUsersTodayMetricsScreen> createState() => _NewUsersTodayMetricsScreenState();
}

class _NewUsersTodayMetricsScreenState extends State<NewUsersTodayMetricsScreen> {
  final ApiClient _api = ApiClient();
  bool _loading = true;
  List<Map<String, dynamic>> _users = [];

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    setState(() {
      _loading = true;
    });

    try {
      final allUsers = await _api.getAllUsers();
      final today = DateTime.now();
      final todayStart = DateTime(today.year, today.month, today.day);
      
      final newUsers = allUsers.where((u) {
        try {
          final dateJoined = u['date_joined'];
          if (dateJoined == null) return false;
          final joined = DateTime.parse(dateJoined);
          return joined.isAfter(todayStart);
        } catch (_) {
          return false;
        }
      }).toList();

      setState(() {
        _users = newUsers;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return BaseScaffold(
      title: 'New Users',
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _users.isEmpty
              ? const Center(child: Text('No new users today'))
              : ResponsiveListView(
                  itemCount: _users.length,
                  itemBuilder: (_, i) {
                    final user = _users[i];
                    final name = user['full_name'] ?? user['username'] ?? 'User ${user['id'] ?? i}';
                    return Card(child: ListTile(title: Text(name), leading: const Icon(Icons.person_add)));
                  },
                ),
    );
  }
}

class FilteredSessionsListScreen extends StatefulWidget {
  final String? status;
  
  const FilteredSessionsListScreen({super.key, this.status});

  @override
  State<FilteredSessionsListScreen> createState() => _FilteredSessionsListScreenState();
}

class _FilteredSessionsListScreenState extends State<FilteredSessionsListScreen> {
  final ApiClient _api = ApiClient();
  bool _loading = true;
  List<Map<String, dynamic>> _sessions = [];
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadSessions();
  }

  Future<void> _loadSessions() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      // Map status filter to API format
      String? apiStatus;
      if (widget.status != null) {
        switch (widget.status!.toLowerCase()) {
          case 'completed':
            apiStatus = 'completed';
            break;
          case 'scheduled':
            apiStatus = 'scheduled';
            break;
          case 'in_progress':
            apiStatus = 'in_progress';
            break;
          case 'missed':
            apiStatus = 'missed';
            break;
          case 'cancelled':
            apiStatus = 'cancelled';
            break;
          case 'pending':
            apiStatus = 'pending';
            break;
          default:
            apiStatus = null;
        }
      }
      
      // Get all sessions from backend with status filter
      // If status is null (Daily Sessions), filter by today's date
      // If status is 'completed', show ALL completed sessions (no date filter)
      final allSessions = await _api.getAllSessions(
        status: apiStatus,
        date: (widget.status == null) ? 'today' : null,  // Daily Sessions = today only, Completed = all
      );
      
      // The backend AdminSessionsListView already applies the correct filtering
      // When status_filter is provided, it returns all filtered sessions in 'results'
      // So we can use the sessions directly without additional client-side filtering
      // This ensures the count matches what's displayed
      setState(() {
        _sessions = allSessions;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _loading = false;
        _errorMessage = 'Failed to load sessions: ${e.toString()}';
      });
    }
  }

  String _getStatusTitle() {
    switch (widget.status?.toLowerCase()) {
      case 'completed':
        return 'Completed Sessions';
      case 'scheduled':
        return 'Scheduled Sessions';
      case 'in_progress':
        return 'In Progress Sessions';
      case 'missed':
        return 'Missed Sessions';
      case 'cancelled':
        return 'Cancelled Sessions';
      case 'pending':
        return 'Pending Sessions';
      default:
        return 'All Sessions';
    }
  }


  String _formatDate(String? dateString) {
    if (dateString == null) return 'N/A';
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return dateString;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BaseScaffold(
      title: _getStatusTitle(),
      onBack: () {
        // Use Navigator.pop() since this screen was pushed using Navigator.push
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        } else {
          // Fallback: navigate to sessions metrics page
          GoRouter.of(context).go('/metrics/daily-sessions');
        }
      },
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, size: 64, color: Colors.red),
                      const SizedBox(height: 16),
                      Text(
                        _errorMessage!,
                        style: const TextStyle(color: Colors.red),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadSessions,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : _sessions.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.inbox, size: 64, color: Colors.grey.shade400),
                          const SizedBox(height: 16),
                          Text(
                            'No ${widget.status ?? ''} sessions found',
                            style: TextStyle(color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    )
                  : ResponsiveListView(
                      itemCount: _sessions.length,
                      itemBuilder: (_, i) {
                        final session = _sessions[i];
                        // Use the filter status for display, not the actual session status
                        // This ensures consistency - if viewing "Scheduled Sessions", all show as "SCHEDULED"
                        // If no filter, use the actual session status
                        final displayStatus = widget.status ?? (session['session_status'] ?? session['status'] ?? 'unknown').toString();
                        
                        // Extract user name from various possible structures
                        String userName = 'Unknown';
                        if (session['user_name'] != null) {
                          userName = session['user_name'].toString();
                        } else if (session['user'] != null) {
                          if (session['user'] is Map) {
                            userName = session['user']['full_name'] ?? 
                                       session['user']['username'] ?? 
                                       'Unknown';
                          } else if (session['user'] is String) {
                            userName = session['user'];
                          }
                        }
                        
                        // Extract counsellor name
                        String? counsellorName;
                        if (session['counsellor_name'] != null) {
                          counsellorName = session['counsellor_name'].toString();
                        } else if (session['counsellor'] != null) {
                          if (session['counsellor'] is Map) {
                            counsellorName = session['counsellor']['full_name'] ?? 
                                            session['counsellor']['username'];
                          } else if (session['counsellor'] is String) {
                            counsellorName = session['counsellor'];
                          }
                        }
                        
                        final startTime = session['start_time'] ?? session['scheduled_at'];
                        final completedAt = session['completed_at'] ?? session['actual_end_time'];
                        final sessionType = session['session_type'] ?? session['type'] ?? 'Session';
                        
                        // Get color and icon based on display status (filter status)
                        final statusColor = _getStatusColorForStatus(displayStatus);
                        final statusIcon = _getStatusIconForStatus(displayStatus);
                        
                        return Card(
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: statusColor.withOpacity(0.1),
                              child: Icon(
                                statusIcon,
                                color: statusColor,
                                size: 20,
                              ),
                            ),
                            title: Text(
                              userName,
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Type: $sessionType', style: const TextStyle(fontSize: 12)),
                                if (counsellorName != null)
                                  Text('Counsellor: $counsellorName', style: const TextStyle(fontSize: 12)),
                                if (startTime != null)
                                  Text('Start: ${_formatDate(startTime)}', style: const TextStyle(fontSize: 12)),
                                if (completedAt != null)
                                  Text('Completed: ${_formatDate(completedAt)}', style: const TextStyle(fontSize: 12)),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: statusColor.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: statusColor.withOpacity(0.3)),
                                  ),
                                  child: Text(
                                    displayStatus.toUpperCase().replaceAll('_', ' '),
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: statusColor,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            isThreeLine: true,
                          ),
                        );
                      },
                    ),
    );
  }

  IconData _getStatusIconForStatus(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
      case 'ended':
        return Icons.check_circle;
      case 'scheduled':
      case 'queued':
        return Icons.schedule;
      case 'in_progress':
      case 'active':
        return Icons.play_circle;
      case 'missed':
      case 'no_show':
        return Icons.cancel;
      case 'cancelled':
        return Icons.block;
      case 'pending':
        return Icons.pending_actions;
      default:
        return Icons.event;
    }
  }
  
  Color _getStatusColorForStatus(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
      case 'ended':
        return Colors.green;
      case 'scheduled':
      case 'queued':
        return Colors.orange;
      case 'in_progress':
      case 'active':
        return Colors.blue;
      case 'missed':
      case 'no_show':
        return Colors.red;
      case 'cancelled':
        return Colors.grey;
      case 'pending':
        return Colors.purple;
      default:
        return Colors.blue;
    }
  }
}

