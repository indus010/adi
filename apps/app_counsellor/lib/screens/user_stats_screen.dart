import 'package:flutter/material.dart';
import 'package:common/api/api_client.dart';
import 'package:common/widgets/widgets.dart';
import '../main.dart';

class UserStatsScreen extends StatefulWidget {
  final int userId;

  const UserStatsScreen({super.key, required this.userId});

  @override
  State<UserStatsScreen> createState() => _UserStatsScreenState();
}

class _UserStatsScreenState extends State<UserStatsScreen> {
  final ApiClient _apiClient = ApiClient();
  bool _isLoading = true;
  Map<String, dynamic>? _stats;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadUserStats();
  }

  Future<void> _loadUserStats() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final stats = await _apiClient.getUserStats(widget.userId);
      setState(() {
        _stats = stats;
        _isLoading = false;
      });
    } catch (e) {
      appLogger.error('Error loading user stats: $e');
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
      if (mounted) {
        showErrorSnackBar(context, 'Failed to load user stats: ${e.toString()}');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_stats?['user']?['full_name'] ?? 'User Stats'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadUserStats,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
                      const SizedBox(height: 16),
                      Text(
                        'Error loading user stats',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: _loadUserStats,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : _stats == null
                  ? const Center(child: Text('No data available'))
                  : RefreshIndicator(
                      onRefresh: _loadUserStats,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildProfileSection(),
                            const SizedBox(height: 16),
                            _buildMoodStatsSection(),
                            const SizedBox(height: 16),
                            _buildWellnessTasksSection(),
                            const SizedBox(height: 16),
                            _buildMeditationSection(),
                            const SizedBox(height: 16),
                            _buildBreathingSection(),
                            const SizedBox(height: 16),
                            _buildJournalSection(),
                            const SizedBox(height: 16),
                            _buildContentInteractionsSection(),
                            const SizedBox(height: 16),
                            _buildPreviousConnectionsSection(),
                            const SizedBox(height: 16),
                            _buildRecentActivitySection(),
                            const SizedBox(height: 16),
                            _buildAssessmentsSection(),
                            const SizedBox(height: 16),
                            _buildPreviousFeedbackSection(),
                            const SizedBox(height: 16),
                            _buildMedicationsSection(),
                            const SizedBox(height: 16),
                            _buildExercisesSection(),
                            const SizedBox(height: 16),
                            _buildPendingBlocksSection(),
                          ],
                        ),
                      ),
                    ),
    );
  }

  Widget _buildProfileSection() {
    final user = _stats!['user'] as Map<String, dynamic>? ?? {};
    final profile = _stats!['profile'] as Map<String, dynamic>? ?? {};

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  child: Text(
                    (user['full_name'] as String? ?? 'U')[0].toUpperCase(),
                    style: const TextStyle(fontSize: 24),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user['full_name'] as String? ?? 'Unknown User',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        user['username'] as String? ?? '',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              children: [
                Expanded(
                  child: _buildStatItem('Age', profile['age']?.toString() ?? 'N/A'),
                ),
                Expanded(
                  child: _buildStatItem('Gender', profile['gender']?.toString() ?? 'N/A'),
                ),
                Expanded(
                  child: _buildStatItem('Wallet', '${profile['wallet_minutes'] ?? 0} min'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Widget _buildMoodStatsSection() {
    final moodStats = _stats!['mood_stats'] as Map<String, dynamic>? ?? {};

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Mood Statistics',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildStatBox(
                    'Current Mood',
                    moodStats['current_mood']?.toString() ?? 'N/A',
                    Icons.mood,
                    Colors.blue,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatBox(
                    '30-Day Avg',
                    moodStats['average_mood_30d']?.toStringAsFixed(1) ?? 'N/A',
                    Icons.trending_up,
                    Colors.green,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatBox(
                    'Total Logs',
                    moodStats['total_logs']?.toString() ?? '0',
                    Icons.assessment,
                    Colors.purple,
                  ),
                ),
              ],
            ),
            if ((moodStats['recent_moods'] as List?)?.isNotEmpty == true) ...[
              const SizedBox(height: 16),
              const Text(
                'Recent Mood Logs',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ...(moodStats['recent_moods'] as List).take(5).map((mood) {
                return ListTile(
                  dense: true,
                  leading: Icon(Icons.circle, size: 12, color: _getMoodColor(mood['value'])),
                  title: Text('Mood: ${mood['value']}'),
                  subtitle: Text(_formatDate(mood['date'])),
                  trailing: mood['notes']?.toString().isNotEmpty == true
                      ? const Icon(Icons.note, size: 16)
                      : null,
                );
              }),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatBox(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildWellnessTasksSection() {
    final tasks = _stats!['wellness_tasks'] as Map<String, dynamic>? ?? {};

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Wellness Tasks',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Chip(
                  label: Text(
                    '${tasks['completion_rate']?.toStringAsFixed(0) ?? 0}% Complete',
                  ),
                  backgroundColor: Colors.green.withOpacity(0.2),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildStatBox(
                    'Total',
                    tasks['total']?.toString() ?? '0',
                    Icons.task,
                    Colors.blue,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatBox(
                    'Completed',
                    tasks['completed']?.toString() ?? '0',
                    Icons.check_circle,
                    Colors.green,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatBox(
                    'Pending',
                    tasks['pending']?.toString() ?? '0',
                    Icons.pending,
                    Colors.orange,
                  ),
                ),
              ],
            ),
            if ((tasks['pending_tasks'] as List?)?.isNotEmpty == true) ...[
              const SizedBox(height: 16),
              const Text(
                'Pending Tasks',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ...(tasks['pending_tasks'] as List).map((task) {
                return ListTile(
                  dense: true,
                  leading: const Icon(Icons.pending_actions, size: 20),
                  title: Text(task['title']?.toString() ?? ''),
                  subtitle: Text(
                    'Category: ${task['category']?.toString() ?? ''}',
                    style: TextStyle(fontSize: 12),
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMeditationSection() {
    final meditation = _stats!['meditation'] as Map<String, dynamic>? ?? {};

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Meditation Sessions',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Chip(
                  label: Text(
                    '${meditation['completion_rate']?.toStringAsFixed(0) ?? 0}%',
                  ),
                  backgroundColor: Colors.purple.withOpacity(0.2),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildStatBox(
                    'Total',
                    meditation['total_sessions']?.toString() ?? '0',
                    Icons.self_improvement,
                    Colors.purple,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatBox(
                    'Completed',
                    meditation['completed_sessions']?.toString() ?? '0',
                    Icons.check_circle,
                    Colors.green,
                  ),
                ),
              ],
            ),
            if ((meditation['recent_sessions'] as List?)?.isNotEmpty == true) ...[
              const SizedBox(height: 16),
              const Text(
                'Recent Sessions',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ...(meditation['recent_sessions'] as List).map((session) {
                return ListTile(
                  dense: true,
                  leading: const Icon(Icons.self_improvement, size: 20),
                  title: Text('Session #${session['content_id']}'),
                  subtitle: Text(
                    'Progress: ${session['progress']}% • ${_formatDuration(session['duration'])}',
                    style: TextStyle(fontSize: 12),
                  ),
                  trailing: Text(
                    _formatDate(session['created_at']),
                    style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBreathingSection() {
    final breathing = _stats!['breathing'] as Map<String, dynamic>? ?? {};

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Breathing Sessions',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            _buildStatBox(
              'Total Sessions',
              breathing['total_sessions']?.toString() ?? '0',
              Icons.air,
              Colors.cyan,
            ),
            if ((breathing['recent_sessions'] as List?)?.isNotEmpty == true) ...[
              const SizedBox(height: 16),
              const Text(
                'Recent Sessions',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ...(breathing['recent_sessions'] as List).map((session) {
                return ListTile(
                  dense: true,
                  leading: const Icon(Icons.air, size: 20),
                  title: Text('${session['cycles']} cycles'),
                  subtitle: Text(
                    'Duration: ${_formatDuration(session['total_duration'])}',
                    style: TextStyle(fontSize: 12),
                  ),
                  trailing: Text(
                    _formatDate(session['created_at']),
                    style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildJournalSection() {
    final journal = _stats!['journal'] as Map<String, dynamic>? ?? {};

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Journal Entries',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Chip(
                  label: Text('${journal['total_entries'] ?? 0} total'),
                  backgroundColor: Colors.amber.withOpacity(0.2),
                ),
              ],
            ),
            if ((journal['recent_entries'] as List?)?.isNotEmpty == true) ...[
              const SizedBox(height: 12),
              ...(journal['recent_entries'] as List).take(5).map((entry) {
                return ListTile(
                  dense: true,
                  leading: Text(
                    entry['emoji']?.toString() ?? '📝',
                    style: const TextStyle(fontSize: 20),
                  ),
                  title: Text(entry['entry']?.toString() ?? ''),
                  subtitle: Text(
                    entry['preview']?.toString() ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12),
                  ),
                  trailing: Text(
                    _formatDate(entry['date']),
                    style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                  ),
                );
              }),
            ] else
              const Padding(
                padding: EdgeInsets.all(16.0),
                child: Text('No journal entries yet'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildContentInteractionsSection() {
    final content = _stats!['content_interactions'] as Map<String, dynamic>? ?? {};

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Content & Resources',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildStatBox(
                    'Viewed',
                    content['resources_viewed']?.toString() ?? '0',
                    Icons.visibility,
                    Colors.blue,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatBox(
                    'Completed',
                    content['resources_completed']?.toString() ?? '0',
                    Icons.check_circle,
                    Colors.green,
                  ),
                ),
              ],
            ),
            if ((content['pending_resources'] as List?)?.isNotEmpty == true) ...[
              const SizedBox(height: 16),
              const Text(
                'Pending Resources/Blogs',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ...(content['pending_resources'] as List).take(5).map((resource) {
                return ListTile(
                  dense: true,
                  leading: const Icon(Icons.article, size: 20),
                  title: Text(resource['title']?.toString() ?? ''),
                  subtitle: Text(
                    'Category: ${resource['category']?.toString() ?? ''}',
                    style: TextStyle(fontSize: 12),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPreviousConnectionsSection() {
    final connections = _stats!['previous_connections'] as Map<String, dynamic>? ?? {};

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Previous Connections',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildStatBox(
                    'Chats',
                    connections['total_chats']?.toString() ?? '0',
                    Icons.chat,
                    Colors.blue,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatBox(
                    'Calls',
                    connections['total_calls']?.toString() ?? '0',
                    Icons.phone,
                    Colors.green,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatBox(
                    'Sessions',
                    connections['total_sessions']?.toString() ?? '0',
                    Icons.event,
                    Colors.purple,
                  ),
                ),
              ],
            ),
            if ((connections['recent_chats'] as List?)?.isNotEmpty == true) ...[
              const SizedBox(height: 16),
              const Text(
                'Recent Chats',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ...(connections['recent_chats'] as List).take(3).map((chat) {
                return ListTile(
                  dense: true,
                  leading: const Icon(Icons.chat_bubble, size: 20),
                  title: Text('Chat #${chat['id']}'),
                  subtitle: Text(
                    '${chat['message_count']} messages • ${chat['status']}',
                    style: TextStyle(fontSize: 12),
                  ),
                  trailing: Text(
                    _formatDate(chat['created_at']),
                    style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRecentActivitySection() {
    final activities = _stats!['recent_activity'] as List? ?? [];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Recent Activity',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (activities.isNotEmpty) ...[
              const SizedBox(height: 12),
              ...activities.take(10).map((activity) {
                return ListTile(
                  dense: true,
                  leading: const Icon(Icons.history, size: 20),
                  title: Text(activity['screen_name']?.toString() ?? 'Unknown'),
                  subtitle: Text(
                    activity['activity_type']?.toString() ?? '',
                    style: TextStyle(fontSize: 12),
                  ),
                  trailing: Text(
                    _formatDate(activity['created_at']),
                    style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                  ),
                );
              }),
            ] else
              const Padding(
                padding: EdgeInsets.all(16.0),
                child: Text('No recent activity'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildAssessmentsSection() {
    final assessments = _stats!['assessments'] as List? ?? [];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Assessment Results',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (assessments.isNotEmpty) ...[
              const SizedBox(height: 12),
              ...assessments.map((result) {
                return ListTile(
                  dense: true,
                  leading: const Icon(Icons.quiz, size: 20),
                  title: Text('Assessment #${result['assessment_id']}'),
                  subtitle: Text(
                    'Score: ${result['score']}',
                    style: TextStyle(fontSize: 12),
                  ),
                  trailing: result['completed_at'] != null
                      ? Text(
                          _formatDate(result['completed_at']),
                          style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                        )
                      : const Text('Incomplete'),
                );
              }),
            ] else
              const Padding(
                padding: EdgeInsets.all(16.0),
                child: Text('No assessments completed'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviousFeedbackSection() {
    final feedback = _stats!['previous_feedback'] as List? ?? [];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Previous Feedback & Suggestions',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (feedback.isNotEmpty) ...[
              const SizedBox(height: 12),
              ...feedback.map((item) {
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  color: _getPriorityColor(item['priority']).withOpacity(0.1),
                  child: ListTile(
                    dense: true,
                    leading: Icon(
                      Icons.feedback,
                      size: 20,
                      color: _getPriorityColor(item['priority']),
                    ),
                    title: Text(
                      item['issue_category']?.toString() ?? 'Feedback',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item['feedback_text']?.toString() ?? '',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Chip(
                              label: Text(
                                item['priority']?.toString().toUpperCase() ?? '',
                                style: const TextStyle(fontSize: 10),
                              ),
                              backgroundColor: _getPriorityColor(item['priority']).withOpacity(0.2),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _formatDate(item['created_at']),
                              style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ] else
              const Padding(
                padding: EdgeInsets.all(16.0),
                child: Text('No previous feedback'),
              ),
          ],
        ),
      ),
    );
  }

  Color _getMoodColor(dynamic value) {
    final mood = (value is num) ? value.toDouble() : 0.0;
    if (mood >= 4.0) return Colors.green;
    if (mood >= 3.0) return Colors.blue;
    if (mood >= 2.0) return Colors.orange;
    return Colors.red;
  }

  Color _getPriorityColor(String? priority) {
    switch (priority?.toLowerCase()) {
      case 'critical':
        return Colors.red;
      case 'high':
        return Colors.orange;
      case 'medium':
        return Colors.amber;
      case 'low':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null) return 'Unknown';
    try {
      final date = DateTime.parse(dateStr);
      final now = DateTime.now();
      final difference = now.difference(date);

      if (difference.inDays == 0) {
        return 'Today';
      } else if (difference.inDays == 1) {
        return 'Yesterday';
      } else if (difference.inDays < 7) {
        return '${difference.inDays} days ago';
      } else {
        return '${date.day}/${date.month}/${date.year}';
      }
    } catch (e) {
      return dateStr;
    }
  }

  String _formatDuration(int? seconds) {
    if (seconds == null) return '0s';
    if (seconds < 60) return '${seconds}s';
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    if (minutes < 60) {
      return remainingSeconds > 0 ? '${minutes}m ${remainingSeconds}s' : '${minutes}m';
    }
    final hours = minutes ~/ 60;
    final remainingMinutes = minutes % 60;
    return '${hours}h ${remainingMinutes}m';
  }

  Widget _buildMedicationsSection() {
    final medications = _stats!['medications'] as Map<String, dynamic>? ?? {};

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Medications',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Chip(
                  label: Text('${medications['total'] ?? 0} total'),
                  backgroundColor: Colors.blue.withOpacity(0.2),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildStatBox(
                    'Active',
                    medications['active']?.toString() ?? '0',
                    Icons.medication,
                    Colors.green,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatBox(
                    'Pending',
                    medications['pending']?.toString() ?? '0',
                    Icons.pending,
                    Colors.orange,
                  ),
                ),
              ],
            ),
            if ((medications['active_prescriptions'] as List?)?.isNotEmpty == true) ...[
              const SizedBox(height: 16),
              const Text(
                'Active Medications',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ...(medications['active_prescriptions'] as List).map((rx) {
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  color: Colors.green.withOpacity(0.1),
                  child: ListTile(
                    dense: true,
                    leading: const Icon(Icons.medication, size: 20, color: Colors.green),
                    title: Text(
                      rx['medication']?.toString() ?? 'Unknown',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (rx['strength']?.toString().isNotEmpty == true)
                          Text('Strength: ${rx['strength']}'),
                        if (rx['frequency']?.toString().isNotEmpty == true)
                          Text('Frequency: ${rx['frequency']}'),
                        if (rx['duration']?.toString().isNotEmpty == true)
                          Text('Duration: ${rx['duration']}'),
                        if (rx['doctor_name']?.toString().isNotEmpty == true)
                          Text('Prescribed by: ${rx['doctor_name']}'),
                      ],
                    ),
                  ),
                );
              }),
            ],
            if ((medications['pending_prescriptions'] as List?)?.isNotEmpty == true) ...[
              const SizedBox(height: 16),
              const Text(
                'Pending Prescriptions',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ...(medications['pending_prescriptions'] as List).map((rx) {
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  color: Colors.orange.withOpacity(0.1),
                  child: ListTile(
                    dense: true,
                    leading: const Icon(Icons.pending, size: 20, color: Colors.orange),
                    title: Text(
                      rx['medication']?.toString() ?? 'Unknown',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text('Awaiting doctor signature'),
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildExercisesSection() {
    final exercises = _stats!['exercises'] as Map<String, dynamic>? ?? {};

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Exercises & Activities',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Chip(
                  label: Text(
                    '${exercises['completion_rate']?.toStringAsFixed(0) ?? 0}% Complete',
                  ),
                  backgroundColor: Colors.purple.withOpacity(0.2),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildStatBox(
                    'Total',
                    exercises['total']?.toString() ?? '0',
                    Icons.fitness_center,
                    Colors.purple,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatBox(
                    'Completed',
                    exercises['completed']?.toString() ?? '0',
                    Icons.check_circle,
                    Colors.green,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatBox(
                    'Pending',
                    exercises['pending']?.toString() ?? '0',
                    Icons.pending,
                    Colors.orange,
                  ),
                ),
              ],
            ),
            if ((exercises['recent_exercises'] as List?)?.isNotEmpty == true) ...[
              const SizedBox(height: 16),
              const Text(
                'Recent Exercises',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ...(exercises['recent_exercises'] as List).map((exercise) {
                return ListTile(
                  dense: true,
                  leading: Icon(
                    exercise['is_completed'] == true ? Icons.check_circle : Icons.pending,
                    size: 20,
                    color: exercise['is_completed'] == true ? Colors.green : Colors.orange,
                  ),
                  title: Text(exercise['title']?.toString() ?? ''),
                  subtitle: Text(
                    'Category: ${exercise['category']?.toString() ?? ''}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: Text(
                    _formatDate(exercise['created_at']),
                    style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPendingBlocksSection() {
    final pendingBlocks = _stats!['pending_blocks'] as List? ?? [];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Pending Blocks',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Chip(
                  label: Text('${pendingBlocks.length} pending'),
                  backgroundColor: Colors.red.withOpacity(0.2),
                ),
              ],
            ),
            if (pendingBlocks.isNotEmpty) ...[
              const SizedBox(height: 12),
              ...pendingBlocks.map((block) {
                final daysPending = block['days_pending'] ?? 0;
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  color: daysPending > 7 
                      ? Colors.red.withOpacity(0.1) 
                      : Colors.orange.withOpacity(0.1),
                  child: ListTile(
                    dense: true,
                    leading: Icon(
                      Icons.block,
                      size: 20,
                      color: daysPending > 7 ? Colors.red : Colors.orange,
                    ),
                    title: Text(
                      block['title']?.toString() ?? 'Unknown',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Category: ${block['category']?.toString() ?? ''}'),
                        Text(
                          'Pending for $daysPending day${daysPending != 1 ? 's' : ''}',
                          style: TextStyle(
                            color: daysPending > 7 ? Colors.red : Colors.orange,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    trailing: Text(
                      _formatDate(block['created_at']),
                      style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                    ),
                  ),
                );
              }),
            ] else
              const Padding(
                padding: EdgeInsets.all(16.0),
                child: Text('No pending blocks'),
              ),
          ],
        ),
      ),
    );
  }
}

