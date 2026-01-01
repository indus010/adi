import 'dart:async';
import 'package:flutter/material.dart';
import 'package:common/api/api_client.dart';
import '../widgets/localized_widget_mixin.dart';

class BreathingPage extends StatefulWidget {
  const BreathingPage({super.key});

  @override
  State<BreathingPage> createState() => _BreathingPageState();
}

class _BreathingPageState extends State<BreathingPage>
    with SingleTickerProviderStateMixin, LocalizedWidgetMixin {
  late AnimationController _controller;
  final ApiClient _api = ApiClient();
  
  bool _running = false;
  String _currentPhase = 'Ready'; // 'Inhale', 'Exhale', 'Ready'
  
  // Duration selection (in minutes)
  int _selectedDurationMinutes = 3;
  final List<int> _durationOptions = [1, 2, 3, 5, 10, 15];
  
  // Auto-calculated breathing pattern based on duration
  int _inhaleSeconds = 4;
  int _exhaleSeconds = 4;
  String _breathingLevel = 'Normal'; // 'Normal', 'Intermediate', 'Advanced', 'Pro'
  
  // Counts
  int _inhaleCount = 0;
  int _exhaleCount = 0;
  
  // Session tracking
  DateTime? _sessionStartTime;
  int? _currentSessionId;
  bool _saving = false;
  int _totalSessionSeconds = 0; // Total selected duration in seconds
  
  // History
  List<BreathingSession> _sessionHistory = [];
  bool _loadingHistory = false;
  DateTime? _selectedDate; // Selected date for filtering sessions
  
  // Timer for total session countdown
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _calculateBreathingPattern();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(seconds: _inhaleSeconds),
    );
    _controller.addStatusListener((status) {
      if (!mounted) return;
      
      if (status == AnimationStatus.completed) {
        setState(() {
          if (_currentPhase == 'Inhale') {
            _currentPhase = 'Exhale';
            _inhaleCount++;
            _controller.duration = Duration(seconds: _exhaleSeconds);
            _controller.reset();
            _controller.forward();
          } else if (_currentPhase == 'Exhale') {
            _currentPhase = 'Inhale';
            _exhaleCount++;
            _controller.duration = Duration(seconds: _inhaleSeconds);
            _controller.reset();
            _controller.forward();
          }
        });
      }
    });
    _loadHistory();
  }
  
  /// Calculate breathing pattern based on selected duration
  /// Progressive difficulty: Normal -> Intermediate -> Advanced -> Pro
  void _calculateBreathingPattern() {
    setState(() {
      if (_selectedDurationMinutes <= 2) {
        // Beginner/Normal: 4-4 pattern
        _inhaleSeconds = 4;
        _exhaleSeconds = 4;
        _breathingLevel = 'Normal';
      } else if (_selectedDurationMinutes <= 3) {
        // Intermediate: 4-6 pattern
        _inhaleSeconds = 4;
        _exhaleSeconds = 6;
        _breathingLevel = 'Intermediate';
      } else if (_selectedDurationMinutes <= 5) {
        // Advanced: 5-7 pattern
        _inhaleSeconds = 5;
        _exhaleSeconds = 7;
        _breathingLevel = 'Advanced';
      } else {
        // Pro: 6-8 or 7-9 pattern
        if (_selectedDurationMinutes <= 10) {
          _inhaleSeconds = 6;
          _exhaleSeconds = 8;
        } else {
          _inhaleSeconds = 7;
          _exhaleSeconds = 9;
        }
        _breathingLevel = 'Pro';
      }
    });
  }
  
  /// Load breathing session history
  Future<void> _loadHistory() async {
    setState(() {
      _loadingHistory = true;
    });
    
    try {
      final sessions = await _api.fetchBreathingSessions();
      if (mounted) {
        setState(() {
          _sessionHistory = sessions;
          _loadingHistory = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadingHistory = false;
        });
      }
    }
  }
  
  /// Get breathing condition based on session performance
  String _getBreathingCondition() {
    if (_inhaleCount == 0 && _exhaleCount == 0) {
      return 'Not Started';
    }
    
    final totalCycles = (_inhaleCount + _exhaleCount) ~/ 2;
    final avgCycleTime = _inhaleSeconds + _exhaleSeconds;
    final expectedCycles = (_selectedDurationMinutes * 60) ~/ avgCycleTime;
    
    if (totalCycles >= expectedCycles * 0.9) {
      return 'Excellent';
    } else if (totalCycles >= expectedCycles * 0.7) {
      return 'Good';
    } else if (totalCycles >= expectedCycles * 0.5) {
      return 'Fair';
    } else {
      return 'Needs Practice';
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _start() async {
    setState(() {
      _running = true;
      _currentPhase = 'Inhale';
      _sessionStartTime = DateTime.now();
      _totalSessionSeconds = _selectedDurationMinutes * 60;
      _inhaleCount = 0;
      _exhaleCount = 0;
    });
    _controller.duration = Duration(seconds: _inhaleSeconds);
    _controller.reset();
    _controller.forward();
    
    // Start countdown timer for total session
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted && _running && _sessionStartTime != null) {
        setState(() {
          // Trigger rebuild to update countdown
        });
        
        // Auto-stop when time is up
        final elapsed = DateTime.now().difference(_sessionStartTime!).inSeconds;
        if (elapsed >= _totalSessionSeconds) {
          timer.cancel();
          _stop();
        }
      } else {
        timer.cancel();
      }
    });
    
    // Create session in backend
    try {
      final session = await _api.createBreathingSession(
        inhaleSeconds: _inhaleSeconds,
        exhaleSeconds: _exhaleSeconds,
        inhaleCount: 0,
        exhaleCount: 0,
        totalDurationSeconds: 0,
      );
      setState(() {
        _currentSessionId = session.id;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to start session: $e')),
        );
      }
    }
  }
  
  void _onDurationChanged(int? value) {
    if (value != null && !_running) {
      setState(() {
        _selectedDurationMinutes = value;
      });
      _calculateBreathingPattern();
      // Update controller duration if not running
      if (!_running) {
        _controller.duration = Duration(seconds: _inhaleSeconds);
      }
    }
  }

  void _stop() async {
    _countdownTimer?.cancel();
    setState(() {
      _running = false;
      _currentPhase = 'Ready';
    });
    _controller.stop();
    _controller.reset();
    
    // Calculate total duration
    int totalDuration = 0;
    if (_sessionStartTime != null) {
      totalDuration = DateTime.now().difference(_sessionStartTime!).inSeconds;
    }
    
    // Update session in backend
    if (_currentSessionId != null && !_saving) {
      setState(() {
        _saving = true;
      });
      
      try {
        await _api.updateBreathingSession(
          sessionId: _currentSessionId!,
          inhaleCount: _inhaleCount,
          exhaleCount: _exhaleCount,
          totalDurationSeconds: totalDuration,
        );
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Breathing session saved successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          // Reload history to show the new session
          _loadHistory();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to save session: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            _saving = false;
            _currentSessionId = null;
            _sessionStartTime = null;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Breathing'),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        iconTheme: IconThemeData(color: Theme.of(context).appBarTheme.foregroundColor),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            color: Theme.of(context).cardColor,
            elevation: 3,
            child: Padding(
              padding: const EdgeInsets.all(18.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Guided Breathing',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).textTheme.titleLarge?.color,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Set your breathing rhythm and follow the expanding/contracting circle. Press Start to begin.',
                    style: TextStyle(
                      color: Theme.of(context).textTheme.bodySmall?.color,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 18),
                  // Breathing circle
                  Center(
                    child: AnimatedBuilder(
                      animation: _controller,
                      builder: (context, child) {
                        final t = _controller.value;
                        // Scale logic: 
                        // Inhale expands (0.6 to 1.0), Exhale contracts (1.0 to 0.6)
                        final scale = _currentPhase == 'Ready'
                            ? 0.6  // Initial state - smaller bubble
                            : _currentPhase == 'Inhale' 
                                ? 0.6 + (0.4 * t)  // Inhale - expanding from 0.6 to 1.0
                                : 1.0 - (0.4 * t); // Exhale - contracting from 1.0 to 0.6
                        
                        // Color changes: Inhale = Orange, Exhale = Green
                        final color = _currentPhase == 'Ready'
                            ? Theme.of(context).cardColor  // Theme-aware for ready state
                            : _currentPhase == 'Inhale'
                                ? Colors.orange  // Orange for inhale
                                : Colors.green;  // Green for exhale
                        
                        return Transform.scale(
                          scale: scale,
                          child: Container(
                            width: 220,
                            height: 220,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Theme.of(context).shadowColor.withOpacity(0.2),
                                  blurRadius: 12,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    _currentPhase,
                                    style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w600,
                                      color: _currentPhase == 'Ready' 
                                          ? Theme.of(context).colorScheme.onSurface
                                          : Theme.of(context).colorScheme.onPrimary,
                                    ),
                                  ),
                                  if (_running && _currentPhase != 'Ready') ...[
                                    const SizedBox(height: 8),
                                    Text(
                                      '${((_controller.duration?.inSeconds ?? 0) * (1 - t)).ceil()}',
                                      style: TextStyle(
                                        fontSize: 48,
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context).colorScheme.onPrimary,
                                      ),
                                    ),
                                    Text(
                                      'seconds',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Theme.of(context).colorScheme.onPrimary.withOpacity(0.9),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 18),
                  // Total session countdown - visible when running
                  if (_running && _sessionStartTime != null) ...[
                    Builder(
                      builder: (context) {
                        final elapsed = DateTime.now().difference(_sessionStartTime!).inSeconds;
                        final remaining = _totalSessionSeconds - elapsed;
                        final minutes = remaining ~/ 60;
                        final seconds = remaining % 60;
                        
                        return Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
                            ),
                          ),
                          child: Column(
                            children: [
                              Text(
                                'Session Time Remaining ($_selectedDurationMinutes min session)',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                remaining > 0
                                    ? '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}'
                                    : '00:00',
                                style: TextStyle(
                                  fontSize: 36,
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context).colorScheme.primary,
                                  fontFeatures: [const FontFeature.tabularFigures()],
                                ),
                              ),
                              const SizedBox(height: 4),
                              LinearProgressIndicator(
                                value: remaining > 0 ? remaining / _totalSessionSeconds : 0.0,
                                backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.2),
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Theme.of(context).colorScheme.primary,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 18),
                  ],
                  // Duration selection - only visible when not running
                  if (!_running) ...[
                    _buildDurationSelector(),
                    const SizedBox(height: 16),
                    _buildBreathingPatternInfo(),
                    const SizedBox(height: 18),
                  ],
                  // Counts display - only show when running or after stopping with counts
                  if (_running || (_inhaleCount > 0 || _exhaleCount > 0)) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildCountDisplay('Inhale', _inhaleCount),
                        _buildCountDisplay('Exhale', _exhaleCount),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Breathing condition/level display
                    if (!_running && (_inhaleCount > 0 || _exhaleCount > 0)) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.favorite,
                              color: Theme.of(context).colorScheme.primary,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Level: $_breathingLevel | Condition: ${_getBreathingCondition()}',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    const SizedBox(height: 6),
                  ],
                  // Control buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ElevatedButton.icon(
                        onPressed: (_running || _saving) ? null : _start,
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('Start'),
                        style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.primary,
                          foregroundColor: Theme.of(context).colorScheme.onPrimary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton.icon(
                        onPressed: (_running && !_saving) ? _stop : null,
                        icon: const Icon(Icons.stop),
                        label: const Text('Stop'),
                      ),
                    ],
                  ),
                  if (_saving) ...[
                    const SizedBox(height: 12),
                    const Center(
                      child: CircularProgressIndicator(),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Text(
                    'Tip: The breathing pattern adjusts automatically based on duration. Start with shorter sessions and gradually increase. If you feel lightheaded, stop and return to normal breathing.',
                    style: TextStyle(
                      color: Theme.of(context).textTheme.bodySmall?.color,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Session History
                  Divider(),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _selectedDate == null ? 'Recent Sessions' : 'Sessions History',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).textTheme.titleMedium?.color,
                        ),
                      ),
                      if (_loadingHistory)
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Date selector
                  if (_sessionHistory.isNotEmpty && !_loadingHistory) ...[
                    _buildDateSelector(),
                    const SizedBox(height: 12),
                  ],
                  if (_sessionHistory.isEmpty && !_loadingHistory)
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Text(
                        'No sessions yet. Start your first breathing session!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).textTheme.bodySmall?.color,
                        ),
                      ),
                    )
                  else ...[
                    Builder(
                      builder: (context) {
                        final filteredSessions = _getFilteredSessions();
                        if (filteredSessions.isEmpty && _selectedDate != null) {
                          return Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Text(
                              'No sessions found for selected date.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context).textTheme.bodySmall?.color,
                              ),
                            ),
                          );
                        }
                        return Column(
                          children: filteredSessions
                              .map((session) => _buildHistoryItem(session))
                              .toList(),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDurationSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Session Duration',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).textTheme.titleMedium?.color,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _durationOptions.map((minutes) {
            final isSelected = _selectedDurationMinutes == minutes;
            return ChoiceChip(
              label: Text('$minutes min'),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) _onDurationChanged(minutes);
              },
              selectedColor: Theme.of(context).colorScheme.primary.withOpacity(0.3),
              labelStyle: TextStyle(
                color: isSelected
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.onSurface,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildBreathingPatternInfo() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline,
                size: 18,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Text(
                'Auto Pattern: $_breathingLevel Level',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Inhale: ${_inhaleSeconds}s | Exhale: ${_exhaleSeconds}s',
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).textTheme.bodySmall?.color,
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildHistoryItem(BreathingSession session) {
    final totalCycles = (session.inhaleCount + session.exhaleCount) ~/ 2;
    final duration = Duration(seconds: session.totalDurationSeconds);
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    
    // Determine level based on pattern
    String level = 'Normal';
    if (session.inhaleSeconds >= 7) {
      level = 'Pro';
    } else if (session.inhaleSeconds >= 6) {
      level = 'Advanced';
    } else if (session.inhaleSeconds >= 5) {
      level = 'Intermediate';
    }
    
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: Theme.of(context).cardColor,
      child: ListTile(
        dense: true,
        leading: Icon(
          Icons.self_improvement,
          color: Theme.of(context).colorScheme.primary,
        ),
        title: Text(
          '$level Level - ${minutes}m ${seconds}s',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        subtitle: Text(
          '${session.inhaleSeconds}-${session.exhaleSeconds} pattern • $totalCycles cycles',
          style: TextStyle(
            fontSize: 11,
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
          ),
        ),
        trailing: Text(
          _formatDate(session.createdAt),
          style: TextStyle(
            fontSize: 10,
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
          ),
        ),
      ),
    );
  }
  
  String _formatDate(DateTime? date) {
    if (date == null) return '';
    final now = DateTime.now();
    final diff = now.difference(date);
    
    if (diff.inDays == 0) {
      return 'Today';
    } else if (diff.inDays == 1) {
      return 'Yesterday';
    } else if (diff.inDays < 7) {
      return '${diff.inDays}d ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }
  
  /// Get unique dates from session history
  List<DateTime> _getAvailableDates() {
    final dates = <DateTime>{};
    for (final session in _sessionHistory) {
      if (session.createdAt != null) {
        // Normalize to date only (remove time)
        final date = DateTime(
          session.createdAt!.year,
          session.createdAt!.month,
          session.createdAt!.day,
        );
        dates.add(date);
      }
    }
    return dates.toList()..sort((a, b) => b.compareTo(a)); // Sort descending (newest first)
  }
  
  /// Filter sessions by selected date
  List<BreathingSession> _getFilteredSessions() {
    if (_selectedDate == null) {
      return _sessionHistory;
    }
    
    return _sessionHistory.where((session) {
      if (session.createdAt == null) return false;
      final sessionDate = DateTime(
        session.createdAt!.year,
        session.createdAt!.month,
        session.createdAt!.day,
      );
      return sessionDate.isAtSameMomentAs(_selectedDate!);
    }).toList();
  }
  
  /// Format date for display in date selector
  String _formatDateForSelector(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    
    if (date.isAtSameMomentAs(today)) {
      return 'Today';
    } else if (date.isAtSameMomentAs(yesterday)) {
      return 'Yesterday';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  Widget _buildCountDisplay(String label, int count) {
    return Column(
      children: [
        Text(
          '$count',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).primaryColor,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).textTheme.bodySmall?.color,
          ),
        ),
      ],
    );
  }
  
  Widget _buildDateSelector() {
    final availableDates = _getAvailableDates();
    
    if (availableDates.isEmpty) {
      return const SizedBox.shrink();
    }
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Filter by Date',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).textTheme.titleMedium?.color,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            // "All" option
            ChoiceChip(
              label: const Text('All'),
              selected: _selectedDate == null,
              onSelected: (selected) {
                if (selected) {
                  setState(() {
                    _selectedDate = null;
                  });
                }
              },
              selectedColor: Theme.of(context).colorScheme.primary.withOpacity(0.3),
              labelStyle: TextStyle(
                color: _selectedDate == null
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.onSurface,
                fontWeight: _selectedDate == null ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
            // Date options
            ...availableDates.map((date) {
              final isSelected = _selectedDate != null &&
                  date.isAtSameMomentAs(_selectedDate!);
              return ChoiceChip(
                label: Text(_formatDateForSelector(date)),
                selected: isSelected,
                onSelected: (selected) {
                  setState(() {
                    _selectedDate = selected ? date : null;
                  });
                },
                selectedColor: Theme.of(context).colorScheme.primary.withOpacity(0.3),
                labelStyle: TextStyle(
                  color: isSelected
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.onSurface,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
              );
            }),
          ],
        ),
      ],
    );
  }
}
