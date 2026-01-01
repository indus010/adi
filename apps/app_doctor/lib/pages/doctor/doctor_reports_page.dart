import 'package:flutter/material.dart';

import '../../services/doctor_api_service.dart';

class DoctorReportsPage extends StatefulWidget {
  const DoctorReportsPage({super.key});

  @override
  State<DoctorReportsPage> createState() => _DoctorReportsPageState();
}

class _DoctorReportsPageState extends State<DoctorReportsPage> {
  final DoctorApiService _api = DoctorApiService();
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _stats;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadStats());
  }

  Future<void> _loadStats() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await _api.initialize();
      final data = await _api.getStats();
      if (!mounted) return;
      setState(() {
        _stats = data;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Widget _summaryPill({
    required String label,
    required String value,
    IconData? icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, color: Colors.white, size: 16),
            const SizedBox(width: 8),
          ],
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // color scheme available via Theme when needed

    return Scaffold(
      appBar: AppBar(title: const Text('Reports & metrics')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(child: Text('Failed to load stats: $_error'))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF6C63FF), Color(0xFFB347FF)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Performance overview',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _summaryPill(
                              label: 'Today\'s consults',
                              value: '${_stats?['today_consultations'] ?? 0}',
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _summaryPill(
                              label: 'This month',
                              value: '${_stats?['monthly_earnings'] ?? 0}',
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _summaryPill(
                              label: 'Avg rating',
                              value: (_stats?['average_rating'] ?? 0.0)
                                  .toString(),
                              icon: Icons.star,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Consult performance',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                ListTile(
                  leading: const Icon(Icons.schedule_outlined),
                  title: const Text('Average consult duration'),
                  subtitle: const Text('Rolling 7-day average'),
                  trailing: const Text('—'),
                ),
                ListTile(
                  leading: const Icon(Icons.call_made_outlined),
                  title: const Text('Follow-up completion rate'),
                  subtitle: const Text(
                    'Patients who attended scheduled follow-ups',
                  ),
                  trailing: Text(
                    '${(((_stats?['follow_up_rate'] ?? 0.0) as num) * 100).toStringAsFixed(0)}%',
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.event_busy_outlined),
                  title: const Text('No-show rate'),
                  subtitle: const Text('Appointments missed by patients'),
                  trailing: Text(
                    '${(((_stats?['no_show_rate'] ?? 0.0) as num) * 100).toStringAsFixed(0)}%',
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Prescriptions & orders',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                ListTile(
                  leading: const Icon(Icons.medication_outlined),
                  title: const Text('Prescriptions issued'),
                  subtitle: const Text('Last 30 days'),
                  trailing: Text('${_stats?['prescriptions_30d'] ?? 0}'),
                ),
                ListTile(
                  leading: const Icon(Icons.local_pharmacy_outlined),
                  title: const Text('Pending signatures'),
                  subtitle: const Text('Awaiting review before sending'),
                  trailing: Text('${_stats?['pending_prescriptions'] ?? 0}'),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Patient outcomes',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                ListTile(
                  leading: const Icon(Icons.mood_outlined),
                  title: const Text('Average patient rating'),
                  subtitle: const Text('Out of 5.0'),
                  trailing: Text(
                    '${(_stats?['average_rating'] ?? 0.0).toString()}',
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.feedback_outlined),
                  title: const Text('Feedback received'),
                  subtitle: const Text(
                    'Text reviews submitted in the last month',
                  ),
                  trailing: Text('${_stats?['total_reviews'] ?? 0}'),
                ),
              ],
            ),
    );
  }
}
