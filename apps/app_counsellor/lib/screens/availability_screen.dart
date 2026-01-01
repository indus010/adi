import 'package:flutter/material.dart';
import 'package:common/widgets/widgets.dart';
import 'package:common/api/api_client.dart';
import '../main.dart';

class AvailabilityScreen extends StatefulWidget {
  const AvailabilityScreen({super.key});

  @override
  State<AvailabilityScreen> createState() => _AvailabilityScreenState();
}

class _AvailabilityScreenState extends State<AvailabilityScreen> {
  final ApiClient _apiClient = ApiClient();
  bool _isLoading = true;
  bool _isSaving = false;
  
  // Map of day -> list of time slots with their IDs
  final Map<String, List<Map<String, dynamic>>> _weeklySchedule = {
    'Monday': [],
    'Tuesday': [],
    'Wednesday': [],
    'Thursday': [],
    'Friday': [],
    'Saturday': [],
    'Sunday': [],
  };

  // List of blocked times with their IDs
  final List<Map<String, dynamic>> _blockedTimes = [];

  @override
  void initState() {
    super.initState();
    _loadAvailability();
  }

  Future<void> _loadAvailability() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Load time slots
      final timeSlots = await _apiClient.getTimeSlots();
      
      // Group time slots by day
      final Map<String, List<Map<String, dynamic>>> schedule = {
        'Monday': [],
        'Tuesday': [],
        'Wednesday': [],
        'Thursday': [],
        'Friday': [],
        'Saturday': [],
        'Sunday': [],
      };
      
      for (final slot in timeSlots) {
        final day = slot['day_of_week'] as String?;
        if (day != null && schedule.containsKey(day)) {
          schedule[day]!.add(slot);
        }
      }

      // Load blocked times
      final blockedTimes = await _apiClient.getBlockedTimes();

      setState(() {
        _weeklySchedule.clear();
        _weeklySchedule.addAll(schedule);
        _blockedTimes.clear();
        _blockedTimes.addAll(blockedTimes);
        _isLoading = false;
      });
    } catch (e) {
      appLogger.error('Error loading availability: $e');
      if (mounted) {
        showErrorSnackBar(context, 'Failed to load availability: ${e.toString()}');
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Availability'),
        actions: [
          if (_isSaving)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _loadAvailability,
              tooltip: 'Refresh',
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Info Card
            Card(
              color: Colors.blue[50],
              child: const Padding(
                padding: EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Set your weekly availability schedule. Changes are saved automatically to the database.',
                        style: TextStyle(fontSize: 14),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Weekly Schedule
            Text(
              'Weekly Schedule',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),

            ..._weeklySchedule.entries.map((entry) {
              return _buildDayCard(entry.key, entry.value);
            }),

            const SizedBox(height: 24),

            // Blocked Dates (Future feature - not implemented in backend yet)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Blocked Dates (PTO)',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: _addBlockedDate,
                ),
              ],
            ),
            const SizedBox(height: 16),

            if (_blockedTimes.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(
                        Icons.event_available,
                        size: 48,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'No blocked dates',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
              )
            else
              ..._blockedTimes.map(
                (blockedTime) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: const Icon(Icons.event_busy, color: Colors.red),
                    title: Text(_formatBlockedTime(blockedTime)),
                    subtitle: blockedTime['reason'] != null && (blockedTime['reason'] as String).isNotEmpty
                        ? Text(blockedTime['reason'] as String)
                        : null,
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _deleteBlockedTime(blockedTime['id'] as int),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDayCard(String day, List<Map<String, dynamic>> slots) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        title: Text(day, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(
          slots.isEmpty ? 'Unavailable' : '${slots.length} time slot(s)',
          style: TextStyle(
            color: slots.isEmpty ? Colors.red : Colors.green,
            fontSize: 12,
          ),
        ),
        trailing: IconButton(
          icon: const Icon(Icons.add),
          onPressed: () => _addTimeSlot(day),
        ),
        children: [
          if (slots.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'No availability set for this day',
                style: TextStyle(color: Colors.grey[600]),
              ),
            )
          else
            ...slots.map(
              (slot) => ListTile(
                leading: Icon(
                  slot['is_available'] == true ? Icons.access_time : Icons.block,
                  color: slot['is_available'] == true ? Colors.green : Colors.red,
                ),
                title: Text(
                  '${_formatTimeString(slot['start_time'] as String?)} - ${_formatTimeString(slot['end_time'] as String?)}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => _editTimeSlot(day, slot),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      onPressed: () => _deleteTimeSlot(slot['id'] as int, day),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _addTimeSlot(String day) async {
    TimeOfDay? startTime;
    TimeOfDay? endTime;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Add Time Slot - $day'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: const Text('Start Time'),
                subtitle: Text(startTime?.format(context) ?? 'Not selected'),
                trailing: const Icon(Icons.access_time),
                onTap: () async {
                  final time = await showTimePicker(
                    context: context,
                    initialTime: const TimeOfDay(hour: 9, minute: 0),
                  );
                  if (time != null) {
                    setDialogState(() {
                      startTime = time;
                    });
                  }
                },
              ),
              ListTile(
                title: const Text('End Time'),
                subtitle: Text(endTime?.format(context) ?? 'Not selected'),
                trailing: const Icon(Icons.access_time),
                onTap: () async {
                  final time = await showTimePicker(
                    context: context,
                    initialTime: const TimeOfDay(hour: 17, minute: 0),
                  );
                  if (time != null) {
                    setDialogState(() {
                      endTime = time;
                    });
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: startTime != null && endTime != null
                  ? () => Navigator.pop(context, true)
                  : null,
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );

    if (result == true && startTime != null && endTime != null) {
      try {
        setState(() {
          _isSaving = true;
        });

        final startTimeStr = '${startTime!.hour.toString().padLeft(2, '0')}:${startTime!.minute.toString().padLeft(2, '0')}:00';
        final endTimeStr = '${endTime!.hour.toString().padLeft(2, '0')}:${endTime!.minute.toString().padLeft(2, '0')}:00';

        final newSlot = await _apiClient.createTimeSlot(
          dayOfWeek: day,
          startTime: startTimeStr,
          endTime: endTimeStr,
          isAvailable: true,
        );

        setState(() {
          _weeklySchedule[day]?.add(newSlot);
          _isSaving = false;
        });

        if (mounted) {
          showSuccessSnackBar(context, 'Time slot added successfully');
        }
      } catch (e) {
        appLogger.error('Error adding time slot: $e');
        if (mounted) {
          showErrorSnackBar(context, 'Failed to add time slot: ${e.toString()}');
          setState(() {
            _isSaving = false;
          });
        }
      }
    }
  }

  Future<void> _editTimeSlot(String day, Map<String, dynamic> slot) async {
    // Parse existing times
    final startTimeStr = slot['start_time'] as String? ?? '09:00:00';
    final endTimeStr = slot['end_time'] as String? ?? '17:00:00';
    
    final startParts = startTimeStr.split(':');
    final endParts = endTimeStr.split(':');
    
    TimeOfDay? startTime = TimeOfDay(
      hour: int.tryParse(startParts[0]) ?? 9,
      minute: int.tryParse(startParts[1]) ?? 0,
    );
    TimeOfDay? endTime = TimeOfDay(
      hour: int.tryParse(endParts[0]) ?? 17,
      minute: int.tryParse(endParts[1]) ?? 0,
    );

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Edit Time Slot - $day'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: const Text('Start Time'),
                subtitle: Text(startTime?.format(context) ?? 'Not selected'),
                trailing: const Icon(Icons.access_time),
                onTap: () async {
                  final time = await showTimePicker(
                    context: context,
                    initialTime: startTime ?? const TimeOfDay(hour: 9, minute: 0),
                  );
                  if (time != null) {
                    setDialogState(() {
                      startTime = time;
                    });
                  }
                },
              ),
              ListTile(
                title: const Text('End Time'),
                subtitle: Text(endTime?.format(context) ?? 'Not selected'),
                trailing: const Icon(Icons.access_time),
                onTap: () async {
                  final time = await showTimePicker(
                    context: context,
                    initialTime: endTime ?? const TimeOfDay(hour: 17, minute: 0),
                  );
                  if (time != null) {
                    setDialogState(() {
                      endTime = time;
                    });
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: startTime != null && endTime != null
                  ? () => Navigator.pop(context, true)
                  : null,
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (result == true && startTime != null && endTime != null) {
      try {
        final startTimeStr =
            '${startTime!.hour.toString().padLeft(2, '0')}:${startTime!.minute.toString().padLeft(2, '0')}:00';
        final endTimeStr =
            '${endTime!.hour.toString().padLeft(2, '0')}:${endTime!.minute.toString().padLeft(2, '0')}:00';

        Map<String, dynamic> slotData;
        final slotId = slot['id'] as int?;
        if (slotId != null) {
          // Update existing
          slotData = await _apiClient.updateTimeSlot(
            id: slotId,
            startTime: startTimeStr,
            endTime: endTimeStr,
          );
          
          setState(() {
            final index = _weeklySchedule[day]?.indexWhere((s) => s['id'] == slotId);
            if (index != null && index >= 0) {
              _weeklySchedule[day]?[index] = slotData;
            }
          });
        } else {
          // Create new
          slotData = await _apiClient.createTimeSlot(
            dayOfWeek: day,
            startTime: startTimeStr,
            endTime: endTimeStr,
          );
          
          setState(() {
            _weeklySchedule[day]?.add(slotData);
          });
        }

        if (mounted) {
          showSuccessSnackBar(
            context,
            slotId != null
                ? 'Time slot updated successfully'
                : 'Time slot added successfully',
          );
        }
      } catch (e) {
        if (mounted) {
          showErrorSnackBar(context, 'Failed to save time slot: $e');
        }
      }
    }
  }

  Future<void> _deleteTimeSlot(int id, String day) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Time Slot'),
        content: const Text('Are you sure you want to delete this time slot?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        setState(() {
          _isSaving = true;
        });

        await _apiClient.deleteTimeSlot(id);

        setState(() {
          _weeklySchedule[day]?.removeWhere((slot) => slot['id'] == id);
          _isSaving = false;
        });

        if (mounted) {
          showSuccessSnackBar(context, 'Time slot deleted successfully');
        }
      } catch (e) {
        appLogger.error('Error deleting time slot: $e');
        if (mounted) {
          showErrorSnackBar(context, 'Failed to delete time slot: ${e.toString()}');
          setState(() {
            _isSaving = false;
          });
        }
      }
    }
  }

  Future<void> _addBlockedDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (date != null) {
      // Ask for reason (optional)
      final reason = await showDialog<String>(
        context: context,
        builder: (context) {
          String? reasonText;
          return AlertDialog(
            title: const Text('Add Blocked Date'),
            content: TextField(
              decoration: const InputDecoration(
                labelText: 'Reason (optional)',
                hintText: 'e.g., PTO, Holiday, Personal',
              ),
              onChanged: (value) => reasonText = value,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, reasonText),
                child: const Text('Add'),
              ),
            ],
          );
        },
      );

      // reason can be null (user cancelled) or empty string (user didn't enter reason)
      // Only proceed if user didn't cancel (reason is not null, even if empty)
      if (reason != null) {
        try {
          setState(() {
            _isSaving = true;
          });

          final dateStr = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
          
          // Only send reason if it's not empty
          final reasonToSend = reason.isEmpty ? null : reason;
          
          final newBlockedTime = await _apiClient.createBlockedTime(
            startDate: dateStr,
            endDate: dateStr,
            reason: reasonToSend,
            isAllDay: true,
          );

          setState(() {
            _blockedTimes.add(newBlockedTime);
            _isSaving = false;
          });

          if (mounted) {
            showSuccessSnackBar(context, 'Blocked date added successfully');
          }
        } catch (e) {
          appLogger.error('Error adding blocked date: $e');
          if (mounted) {
            showErrorSnackBar(context, 'Failed to add blocked date: ${e.toString()}');
            setState(() {
              _isSaving = false;
            });
          }
        }
      }
    }
  }

  Future<void> _deleteBlockedTime(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Blocked Time'),
        content: const Text('Are you sure you want to delete this blocked time?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        setState(() {
          _isSaving = true;
        });

        await _apiClient.deleteBlockedTime(id);

        setState(() {
          _blockedTimes.removeWhere((bt) => bt['id'] == id);
          _isSaving = false;
        });

        if (mounted) {
          showSuccessSnackBar(context, 'Blocked time deleted successfully');
        }
      } catch (e) {
        appLogger.error('Error deleting blocked time: $e');
        if (mounted) {
          showErrorSnackBar(context, 'Failed to delete blocked time: ${e.toString()}');
          setState(() {
            _isSaving = false;
          });
        }
      }
    }
  }

  String _formatTimeString(String? timeStr) {
    if (timeStr == null) return '--:--';
    final parts = timeStr.split(':');
    if (parts.length >= 2) {
      return '${parts[0].padLeft(2, '0')}:${parts[1].padLeft(2, '0')}';
    }
    return timeStr;
  }

  String _formatBlockedTime(Map<String, dynamic> blockedTime) {
    final startDate = blockedTime['start_date'] as String?;
    final endDate = blockedTime['end_date'] as String?;
    
    if (startDate == null) return 'Unknown date';
    
    try {
      final start = DateTime.parse(startDate);
      if (endDate != null && endDate != startDate) {
        final end = DateTime.parse(endDate);
        return '${_formatDate(start)} - ${_formatDate(end)}';
      }
      return _formatDate(start);
    } catch (e) {
      return startDate;
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}
