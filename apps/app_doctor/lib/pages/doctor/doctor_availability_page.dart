import 'package:flutter/material.dart';
import 'package:demo/services/doctor_api_service.dart';
import 'package:intl/intl.dart';

class DoctorAvailabilityPage extends StatefulWidget {
  final DoctorApiService apiService;

  const DoctorAvailabilityPage({
    super.key,
    required this.apiService,
  });

  @override
  State<DoctorAvailabilityPage> createState() => _DoctorAvailabilityPageState();
}

class _DoctorAvailabilityPageState extends State<DoctorAvailabilityPage> {
  List<Map<String, dynamic>> _timeSlots = [];
  bool _isLoading = false;
  final Map<String, String> _daysOfWeek = {
    'Monday': 'Monday',
    'Tuesday': 'Tuesday',
    'Wednesday': 'Wednesday',
    'Thursday': 'Thursday',
    'Friday': 'Friday',
    'Saturday': 'Saturday',
    'Sunday': 'Sunday',
  };

  @override
  void initState() {
    super.initState();
    _loadTimeSlots();
  }

  Future<void> _loadTimeSlots() async {
    if (!widget.apiService.isAuthenticated) {
      return;
    }

    setState(() => _isLoading = true);
    try {
      final slots = await widget.apiService.getTimeSlots();
      
      // Filter out completed/past slots
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      
      final activeSlots = slots.where((slot) {
        try {
          final dateStr = slot['date'] as String?;
          if (dateStr == null) return false;
          
          // Parse the date
          final slotDate = DateTime.parse(dateStr);
          final slotDateOnly = DateTime(slotDate.year, slotDate.month, slotDate.day);
          
          // Check if the date is in the past
          if (slotDateOnly.isBefore(today)) {
            return false; // Past date - slot is completed
          }
          
          // If it's today, check if the end time has passed
          if (slotDateOnly.year == today.year &&
              slotDateOnly.month == today.month &&
              slotDateOnly.day == today.day) {
            final endTimeStr = slot['end_time'] as String?;
            if (endTimeStr != null) {
              try {
                // Parse time in format HH:mm:ss or HH:mm
                final timeParts = endTimeStr.split(':');
                if (timeParts.length >= 2) {
                  final endHour = int.parse(timeParts[0]);
                  final endMinute = int.parse(timeParts[1]);
                  final slotEndDateTime = DateTime(
                    now.year,
                    now.month,
                    now.day,
                    endHour,
                    endMinute,
                  );
                  
                  // If end time has passed, slot is completed
                  if (slotEndDateTime.isBefore(now)) {
                    return false;
                  }
                }
              } catch (e) {
                // If time parsing fails, keep the slot (err on the side of showing it)
              }
            }
          }
          
          return true; // Slot is still active
        } catch (e) {
          // If date parsing fails, exclude the slot
          return false;
        }
      }).toList();
      
      setState(() {
        _timeSlots = activeSlots;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load availability: $e')),
        );
      }
    }
  }

  Future<void> _addTimeSlot() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => _AddTimeSlotDialog(),
    );

    if (result != null && mounted) {
      try {
        await widget.apiService.createTimeSlot(
          date: result['date'] as String,
          startTime: result['start_time'] as String,
          endTime: result['end_time'] as String,
          sessionDurationMinutes: result['session_duration_minutes'] as int,
        );
        _loadTimeSlots();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Time slot added successfully')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to add time slot: $e')),
          );
        }
      }
    }
  }

  Future<void> _deleteTimeSlot(int id) async {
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
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      try {
        await widget.apiService.deleteTimeSlot(id);
        _loadTimeSlots();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Time slot deleted')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to delete: $e')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Availability'),
        backgroundColor: const Color(0xFF8B5FBF),
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  color: Colors.grey.shade100,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Set your consultation hours and pricing',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      ElevatedButton.icon(
                        onPressed: _addTimeSlot,
                        icon: const Icon(Icons.add),
                        label: const Text('Add Slot'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF8B5FBF),
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _timeSlots.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.calendar_today, size: 64, color: Colors.grey.shade400),
                              const SizedBox(height: 16),
                              Text(
                                'No availability set',
                                style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Add time slots to let patients book consultations',
                                style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _timeSlots.length,
                          itemBuilder: (context, index) {
                            final slot = _timeSlots[index];
                            // Parse date string
                            DateTime? slotDate;
                            try {
                              final dateStr = slot['date'] as String?;
                              if (dateStr != null) {
                                slotDate = DateTime.parse(dateStr);
                              }
                            } catch (e) {
                              // Invalid date format
                            }
                            
                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              child: ListTile(
                                title: Text(
                                  slotDate != null
                                      ? DateFormat('dd MMM yyyy').format(slotDate)
                                      : slot['date'] as String? ?? 'Date not set',
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${slot['start_time']} - ${slot['end_time']}',
                                      style: const TextStyle(fontSize: 14),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Duration: ${slot['session_duration_minutes']} min',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey.shade700,
                                      ),
                                    ),
                                  ],
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      (slot['is_available'] as bool? ?? true)
                                          ? Icons.check_circle
                                          : Icons.cancel,
                                      color: (slot['is_available'] as bool? ?? true)
                                          ? Colors.green
                                          : Colors.red,
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete, color: Colors.red),
                                      onPressed: () => _deleteTimeSlot(slot['id'] as int),
                                    ),
                                  ],
                                ),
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

class _AddTimeSlotDialog extends StatefulWidget {
  @override
  State<_AddTimeSlotDialog> createState() => _AddTimeSlotDialogState();
}

class _AddTimeSlotDialogState extends State<_AddTimeSlotDialog> {
  final _formKey = GlobalKey<FormState>();
  DateTime? _selectedDate;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;
  final _durationCtrl = TextEditingController();
  // price removed from time slots

  @override
  void initState() {
    super.initState();
    // Initialize with empty string, will be calculated when times are selected
    _durationCtrl.text = '';
  }

  @override
  void dispose() {
    _durationCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: now,
      lastDate: DateTime(now.year + 1),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: Color(0xFF8B5FBF)),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  int? _calculateDurationMinutes() {
    if (_startTime != null && _endTime != null) {
      // Convert TimeOfDay to minutes since midnight
      final startMinutes = _startTime!.hour * 60 + _startTime!.minute;
      final endMinutes = _endTime!.hour * 60 + _endTime!.minute;
      
      // Calculate duration in minutes
      if (endMinutes >= startMinutes) {
        // Same day: end time is after start time
        return endMinutes - startMinutes;
      } else {
        // Next day: end time is before start time (e.g., 3 PM to 4 AM next day)
        return (24 * 60 - startMinutes) + endMinutes;
      }
    }
    return null;
  }

  Future<void> _pickStartTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: _startTime ?? TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: Color(0xFF8B5FBF)),
          ),
          child: child!,
        );
      },
    );
    if (time != null) {
      setState(() {
        _startTime = time;
        // Calculate and update duration immediately
        final duration = _calculateDurationMinutes();
        if (duration != null) {
          _durationCtrl.text = duration.toString();
        } else {
          _durationCtrl.text = '';
        }
      });
    }
  }

  Future<void> _pickEndTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: _endTime ?? TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: Color(0xFF8B5FBF)),
          ),
          child: child!,
        );
      },
    );
    if (time != null) {
      setState(() {
        _endTime = time;
        // Calculate and update duration immediately
        final duration = _calculateDurationMinutes();
        if (duration != null) {
          _durationCtrl.text = duration.toString();
        } else {
          _durationCtrl.text = '';
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Time Slot'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                onTap: _pickDate,
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Date',
                    border: OutlineInputBorder(),
                    suffixIcon: Icon(Icons.calendar_today),
                  ),
                  child: Text(
                    _selectedDate != null
                        ? DateFormat('dd MMM yyyy').format(_selectedDate!)
                        : 'Select date',
                    style: TextStyle(
                      color: _selectedDate != null ? Colors.black : Colors.grey,
                    ),
                  ),
                ),
              ),
              if (_formKey.currentState?.validate() == false && _selectedDate == null)
                Padding(
                  padding: const EdgeInsets.only(top: 8.0, left: 12.0),
                  child: Text(
                    'Please select a date',
                    style: TextStyle(color: Colors.red.shade700, fontSize: 12),
                  ),
                ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: _pickStartTime,
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Start Time',
                          border: OutlineInputBorder(),
                        ),
                        child: Text(_startTime?.format(context) ?? 'Select time'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: InkWell(
                      onTap: _pickEndTime,
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'End Time',
                          border: OutlineInputBorder(),
                        ),
                        child: Text(_endTime?.format(context) ?? 'Select time'),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _durationCtrl,
                decoration: InputDecoration(
                  labelText: 'Session Duration (minutes)',
                  border: const OutlineInputBorder(),
                  helperText: _startTime != null && _endTime != null
                      ? 'Automatically calculated from start and end times'
                      : 'Select both start and end times to calculate duration',
                ),
                keyboardType: TextInputType.number,
                readOnly: true,
                enabled: _startTime != null && _endTime != null,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    if (_startTime != null && _endTime != null) {
                      return 'Duration is required';
                    }
                    return null;
                  }
                  if (int.tryParse(value) == null) return 'Invalid number';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              // Consultation cost removed from slot form
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            if (_formKey.currentState!.validate() &&
                _selectedDate != null &&
                _startTime != null &&
                _endTime != null) {
              // Format date as YYYY-MM-DD
              final dateStr = '${_selectedDate!.year}-${_selectedDate!.month.toString().padLeft(2, '0')}-${_selectedDate!.day.toString().padLeft(2, '0')}';
              // Format time as HH:mm:ss (Django TimeField expects this format)
              Navigator.pop(context, {
                'date': dateStr,
                'start_time': '${_startTime!.hour.toString().padLeft(2, '0')}:${_startTime!.minute.toString().padLeft(2, '0')}:00',
                'end_time': '${_endTime!.hour.toString().padLeft(2, '0')}:${_endTime!.minute.toString().padLeft(2, '0')}:00',
                'session_duration_minutes': int.parse(_durationCtrl.text),
                // 'consultation_cost' removed: price is no longer stored per slot
              });
            } else if (_selectedDate == null) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Please select a date')),
              );
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF8B5FBF),
          ),
          child: const Text('Add'),
        ),
      ],
    );
  }
}