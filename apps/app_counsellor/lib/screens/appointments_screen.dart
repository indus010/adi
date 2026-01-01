import 'dart:async';
import 'package:flutter/material.dart';
import 'package:common/api/api_client.dart' hide SessionType;
import 'package:common/widgets/widgets.dart';
import '../models/session.dart';
import '../utils/responsive.dart';
import '../main.dart';
import 'chat_session_screen.dart';
import 'audio_call_screen.dart';

class AppointmentsScreen extends StatefulWidget {
  final String? initialFilter; // 'all', 'upcoming', 'completed', 'cancelled', 'today', 'pending'
  
  const AppointmentsScreen({super.key, this.initialFilter});

  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> {
  final ApiClient _apiClient = ApiClient();
  String _selectedFilter = 'all';
  List<Map<String, dynamic>> _pendingSessions = [];
  bool _isLoading = true;
  List<Session> _sessions = [];
  String? _error;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    if (widget.initialFilter != null) {
      _selectedFilter = widget.initialFilter!;
    }
    _loadSessions();
    // Auto-refresh every 30 seconds for real-time updates
    // Ensures counsellor sees new appointments immediately
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (mounted) {
        _loadSessions();
      }
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadSessions() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // Get appointments from API
      final appointments = await _apiClient.getCounsellorAppointments();
      
      // Always load pending sessions (needed for count badge)
      try {
        _pendingSessions = await _apiClient.getPendingSessions();
      } catch (e) {
        appLogger.warning('Error loading pending sessions: $e');
        _pendingSessions = [];
      }
      
      // Convert to Session objects
      final sessions = appointments.map((appointment) {
        final id = appointment['id'] as int? ?? 0;
        final userId = appointment['user'] as int? ?? 0;
        final userName = appointment['client_name'] as String? ?? 
                        appointment['user_username'] as String? ?? 
                        'Unknown Client';
        final scheduledTimeStr = appointment['start_time'] as String?;
        final sessionType = appointment['session_type'] as String? ?? 'one_on_one';
        final statusStr = appointment['session_status'] as String? ?? 'scheduled';
        
        DateTime? scheduledTime;
        if (scheduledTimeStr != null) {
          try {
            scheduledTime = DateTime.parse(scheduledTimeStr);
          } catch (e) {
            appLogger.warning('Error parsing session time: $e');
            scheduledTime = DateTime.now();
          }
        } else {
          scheduledTime = DateTime.now();
        }
        
        // Map session type
        SessionType type = SessionType.chat;
        if (sessionType == 'one_on_one' || sessionType == 'voice') {
          type = SessionType.voice;
        } else {
          type = SessionType.chat;
        }
        
        // Map status
        SessionStatus status = SessionStatus.scheduled;
        switch (statusStr.toLowerCase()) {
          case 'scheduled':
            status = SessionStatus.scheduled;
            break;
          case 'in_progress':
            status = SessionStatus.inProgress;
            break;
          case 'completed':
            status = SessionStatus.completed;
            break;
          case 'cancelled':
            status = SessionStatus.cancelled;
            break;
          case 'no_show':
            status = SessionStatus.noShow;
            break;
          default:
            status = SessionStatus.scheduled;
        }
        
        // Get duration (default 60 minutes)
        final durationMinutes = 60; // Could be added to the model later
        
        return Session(
          id: id.toString(),
          clientId: userId.toString(),
          clientName: userName,
          counselorId: 'current', // Current counsellor
          scheduledTime: scheduledTime,
          type: type,
          status: status,
          durationMinutes: durationMinutes,
        );
      }).toList();
      
      // Sort by scheduled time (upcoming first)
      sessions.sort((a, b) => a.scheduledTime.compareTo(b.scheduledTime));

      setState(() {
        _sessions = sessions;
        _isLoading = false;
      });
    } catch (e) {
      appLogger.error('Error loading appointments: $e');
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
      if (mounted) {
        showErrorSnackBar(context, 'Failed to load appointments: ${e.toString()}');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredSessions = _filterSessions();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Appointments'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadSessions,
            tooltip: 'Refresh',
          ),
          IconButton(
            icon: const Icon(Icons.calendar_today),
            onPressed: () {
              // Show calendar view (future enhancement)
            },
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
                        'Error loading appointments',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: _loadSessions,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : SafeArea(
                  child: Column(
                    children: [
                      // Filter Chips
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: Responsive.horizontalPadding(context),
                          vertical: 12,
                        ),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _buildFilterChip('All', 'all'),
                              const SizedBox(width: 8),
                              _buildFilterChip('Today', 'today'),
                              const SizedBox(width: 8),
                              _buildFilterChip('Pending', 'pending'),
                              const SizedBox(width: 8),
                              _buildFilterChip('Upcoming', 'upcoming'),
                              const SizedBox(width: 8),
                              _buildFilterChip('Completed', 'completed'),
                              const SizedBox(width: 8),
                              _buildFilterChip('Cancelled', 'cancelled'),
                            ],
                          ),
                        ),
                      ),

                      // Sessions List
                      Expanded(
                        child: filteredSessions.isEmpty
                            ? Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.event_busy,
                                      size: Responsive.isMobile(context) ? 56 : 64,
                                      color: Colors.grey[400],
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      'No appointments found',
                                      style: TextStyle(
                                        color: Colors.grey[600],
                                        fontSize: Responsive.body(context),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    TextButton(
                                      onPressed: _loadSessions,
                                      child: const Text('Refresh'),
                                    ),
                                  ],
                                ),
                              )
                            : ListView.builder(
                                padding: EdgeInsets.symmetric(
                                  horizontal: Responsive.horizontalPadding(context),
                                ),
                                itemCount: filteredSessions.length,
                                itemBuilder: (context, index) {
                                  final session = filteredSessions[index];
                                  return _buildSessionCard(session);
                                },
                              ),
                      ),
                    ],
                  ),
                ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _selectedFilter == value;
    
    // Calculate counts from actual data being displayed (not from stats which includes chats/calls)
    int? count;
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = todayStart.add(const Duration(days: 1));
    
    if (value == 'completed') {
      // Count sessions with completed status from the actual appointments list
      count = _sessions.where((s) => s.status == SessionStatus.completed).length;
    } else if (value == 'pending') {
      count = _pendingSessions.length;
    } else if (value == 'upcoming') {
      // Count scheduled sessions with future start time
      count = _sessions.where((s) => s.status == SessionStatus.scheduled && s.scheduledTime.isAfter(now)).length;
    } else if (value == 'cancelled') {
      // Count cancelled and no_show sessions
      count = _sessions.where((s) => s.status == SessionStatus.cancelled || s.status == SessionStatus.noShow).length;
    } else if (value == 'today') {
      // Count sessions scheduled for today
      count = _sessions.where((s) => 
        s.scheduledTime.isAfter(todayStart) && 
        s.scheduledTime.isBefore(todayEnd)
      ).length;
    } else if (value == 'all') {
      // Count all sessions
      count = _sessions.length;
    }
    
    return FilterChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          if (count != null && count > 0) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: value == 'completed' 
                    ? Colors.green.shade100 
                    : value == 'pending'
                        ? Colors.orange.shade100
                        : value == 'cancelled'
                            ? Colors.red.shade100
                            : Colors.blue.shade100,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: value == 'completed' 
                      ? Colors.green.shade700 
                      : value == 'pending'
                          ? Colors.orange.shade700
                          : value == 'cancelled'
                              ? Colors.red.shade700
                              : Colors.blue.shade700,
                ),
              ),
            ),
          ],
        ],
      ),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _selectedFilter = value;
        });
        // Reload sessions if switching to pending filter
        if (value == 'pending') {
          _loadSessions();
        }
      },
      backgroundColor: Colors.grey[200],
      selectedColor: Theme.of(context).colorScheme.primaryContainer,
    );
  }

  Widget _buildSessionCard(Session session) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 1,
      child: InkWell(
        onTap: () {
          // Navigate to appropriate session screen based on type
          if (session.type == SessionType.chat) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ChatSessionScreen(session: session),
              ),
            );
          } else if (session.type == SessionType.voice) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => AudioCallScreen(session: session),
              ),
            );
          }
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: EdgeInsets.all(Responsive.isMobile(context) ? 12 : 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: Responsive.isMobile(context) ? 22 : 24,
                    backgroundColor: _getSessionTypeColor(
                      session.type,
                    ).withOpacity(0.2),
                    child: Icon(
                      _getSessionTypeIcon(session.type),
                      color: _getSessionTypeColor(session.type),
                      size: Responsive.isMobile(context) ? 20 : 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          session.clientName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _formatDateTime(session.scheduledTime),
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                  _buildStatusBadge(session.status),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _buildInfoChip(
                    session.type.name.toUpperCase(),
                    _getSessionTypeColor(session.type),
                  ),
                  const SizedBox(width: 8),
                  _buildInfoChip('${session.durationMinutes} min', Colors.grey),
                  if (session.isEscalated) ...[
                    const SizedBox(width: 8),
                    _buildInfoChip('ESCALATED', Colors.red),
                  ],
                  if (session.riskLevel != RiskLevel.none) ...[
                    const SizedBox(width: 8),
                    _buildInfoChip(
                      session.riskLevel.name.toUpperCase(),
                      _getRiskLevelColor(session.riskLevel),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(SessionStatus status) {
    Color color;
    String text;

    switch (status) {
      case SessionStatus.scheduled:
        color = Colors.blue;
        text = 'Scheduled';
        break;
      case SessionStatus.inProgress:
        color = Colors.green;
        text = 'In Progress';
        break;
      case SessionStatus.completed:
        color = Colors.grey;
        text = 'Completed';
        break;
      case SessionStatus.cancelled:
        color = Colors.red;
        text = 'Cancelled';
        break;
      case SessionStatus.noShow:
        color = Colors.orange;
        text = 'No Show';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildInfoChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  List<Session> _filterSessions() {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = todayStart.add(const Duration(days: 1));
    
    switch (_selectedFilter) {
      case 'today':
        return _sessions
            .where((s) => 
                s.scheduledTime.isAfter(todayStart) && 
                s.scheduledTime.isBefore(todayEnd))
            .toList();
      case 'pending':
        // Convert pending sessions to Session objects
        return _pendingSessions.map((pending) {
          final id = pending['id'] as int? ?? 0;
          final userId = pending['user'] as int? ?? 0;
          final userName = pending['client_name'] as String? ?? 
                          pending['user_username'] as String? ?? 
                          'Unknown Client';
          final scheduledTimeStr = pending['start_time'] as String?;
          
          DateTime? scheduledTime;
          if (scheduledTimeStr != null) {
            try {
              scheduledTime = DateTime.parse(scheduledTimeStr);
            } catch (e) {
              scheduledTime = DateTime.now();
            }
          } else {
            scheduledTime = DateTime.now();
          }
          
          final sessionType = pending['session_type'] as String? ?? 'one_on_one';
          SessionType type = sessionType == 'one_on_one' || sessionType == 'voice'
              ? SessionType.voice
              : SessionType.chat;
          
          return Session(
            id: id.toString(),
            clientId: userId.toString(),
            clientName: userName,
            counselorId: 'current',
            scheduledTime: scheduledTime,
            type: type,
            status: SessionStatus.scheduled,
            durationMinutes: 60,
          );
        }).toList();
      case 'upcoming':
        return _sessions
            .where((s) => s.status == SessionStatus.scheduled && s.scheduledTime.isAfter(now))
            .toList();
      case 'completed':
        return _sessions
            .where((s) => s.status == SessionStatus.completed)
            .toList();
      case 'cancelled':
        return _sessions
            .where(
              (s) =>
                  s.status == SessionStatus.cancelled ||
                  s.status == SessionStatus.noShow,
            )
            .toList();
      default:
        return _sessions;
    }
  }

  IconData _getSessionTypeIcon(SessionType type) {
    switch (type) {
      case SessionType.voice:
        return Icons.phone;
      case SessionType.chat:
        return Icons.chat;
    }
  }

  Color _getSessionTypeColor(SessionType type) {
    switch (type) {
      case SessionType.voice:
        return Colors.green;
      case SessionType.chat:
        return Colors.purple;
    }
  }

  Color _getRiskLevelColor(RiskLevel level) {
    switch (level) {
      case RiskLevel.none:
        return Colors.green;
      case RiskLevel.low:
        return Colors.yellow;
      case RiskLevel.medium:
        return Colors.orange;
      case RiskLevel.high:
        return Colors.deepOrange;
      case RiskLevel.critical:
        return Colors.red;
    }
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final sessionDate = DateTime(dateTime.year, dateTime.month, dateTime.day);

    String dateStr;
    if (sessionDate == today) {
      dateStr = 'Today';
    } else if (sessionDate == today.add(const Duration(days: 1))) {
      dateStr = 'Tomorrow';
    } else if (sessionDate == today.subtract(const Duration(days: 1))) {
      dateStr = 'Yesterday';
    } else {
      dateStr = '${dateTime.day}/${dateTime.month}/${dateTime.year}';
    }

    final timeStr =
        '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    return '$dateStr at $timeStr';
  }
}
