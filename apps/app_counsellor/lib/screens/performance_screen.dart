import 'package:flutter/material.dart';
import 'package:common/api/api_client.dart';

class PerformanceScreen extends StatefulWidget {
  const PerformanceScreen({super.key});

  @override
  State<PerformanceScreen> createState() => _PerformanceScreenState();
}

class _PerformanceScreenState extends State<PerformanceScreen> {
  final ApiClient _api = ApiClient();
  String _selectedPeriod = 'month';
  bool _loading = true;
  String? _error;

  // Data from API
  Map<String, dynamic> _stats = {};
  List<Map<String, dynamic>> _ratings = [];
  Map<int, int> _ratingCounts = {1: 0, 2: 0, 3: 0, 4: 0, 5: 0};
  int _totalRatings = 0;
  double _avgRating = 0.0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      // Load counselor stats and ratings in parallel
      final results = await Future.wait([
        _api.getCounsellorStats(),
        _api.getSessionRatings(),
      ]);

      final statsData = results[0] as Map<String, dynamic>;
      final ratingsData = results[1] as List<dynamic>;

      // Process rating distribution
      final ratingCounts = <int, int>{1: 0, 2: 0, 3: 0, 4: 0, 5: 0};
      for (var rating in ratingsData) {
        final ratingValue = rating['rating'] as int?;
        if (ratingValue != null && ratingValue >= 1 && ratingValue <= 5) {
          ratingCounts[ratingValue] = (ratingCounts[ratingValue] ?? 0) + 1;
        }
      }

      setState(() {
        _stats = statsData;
        _ratings = ratingsData.cast<Map<String, dynamic>>();
        _ratingCounts = ratingCounts;
        _totalRatings = ratingsData.length;
        // Safely parse average_rating as double
        final avgRatingValue = statsData['average_rating'];
        if (avgRatingValue is double) {
          _avgRating = avgRatingValue;
        } else if (avgRatingValue is int) {
          _avgRating = avgRatingValue.toDouble();
        } else if (avgRatingValue is String) {
          _avgRating = double.tryParse(avgRatingValue) ?? 0.0;
        } else {
          _avgRating = 0.0;
        }
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to load performance data: $e';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Performance & Statistics')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(_error!, style: const TextStyle(color: Colors.red)),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadData,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Period Filter
                      Row(
                        children: [
                          Text(
                            'Time Period:',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: SegmentedButton<String>(
                              segments: const [
                                ButtonSegment(
                                    value: 'week', label: Text('Week')),
                                ButtonSegment(
                                    value: 'month', label: Text('Month')),
                                ButtonSegment(
                                    value: 'year', label: Text('Year')),
                              ],
                              selected: {_selectedPeriod},
                              onSelectionChanged: (Set<String> newSelection) {
                                setState(() {
                                  _selectedPeriod = newSelection.first;
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Performance Stats
                      Text(
                        'Performance Metrics',
                        style: Theme.of(
                          context,
                        )
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 16),

                      Row(
                        children: [
                          Expanded(
                            child: _buildMetricCard(
                              'Sessions',
                              '${_stats['total_sessions'] ?? 0}',
                              'Total sessions',
                              Icons.event,
                              Colors.blue,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildMetricCard(
                              'Rating',
                              _avgRating.toStringAsFixed(1),
                              'Average',
                              Icons.star,
                              Colors.amber,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      Row(
                        children: [
                          Expanded(
                            child: _buildMetricCard(
                              'Chats',
                              '${_stats['queued_chats'] ?? 0}',
                              'Queued',
                              Icons.check_circle,
                              Colors.green,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildMetricCard(
                              'Reviews',
                              '$_totalRatings',
                              'Total ratings',
                              Icons.timer,
                              Colors.purple,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Client Satisfaction
                      Text(
                        'Client Satisfaction',
                        style: Theme.of(
                          context,
                        )
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 16),

                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              _buildRatingRow(5, _ratingCounts[5] ?? 0),
                              _buildRatingRow(4, _ratingCounts[4] ?? 0),
                              _buildRatingRow(3, _ratingCounts[3] ?? 0),
                              _buildRatingRow(2, _ratingCounts[2] ?? 0),
                              _buildRatingRow(1, _ratingCounts[1] ?? 0),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }

  Widget _buildMetricCard(
    String title,
    String value,
    String subtitle,
    IconData icon,
    Color color,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            Text(
              subtitle,
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRatingRow(int stars, int count) {
    final total =
        _totalRatings > 0 ? _totalRatings : 1; // Avoid division by zero
    final percentage = total > 0 ? (count / total * 100).round() : 0;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Row(
            children: [
              Text(
                '$stars',
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.star, color: Colors.amber, size: 16),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: count / total,
                minHeight: 6,
                backgroundColor: Colors.grey[200],
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.amber),
              ),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 60,
            child: Text(
              '$count ($percentage%)',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
          ),
        ],
      ),
    );
  }
}
