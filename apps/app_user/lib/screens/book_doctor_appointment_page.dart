import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:common/api/api_client.dart';
import 'package:common/widgets/widgets.dart';

class BookDoctorAppointmentPage extends StatefulWidget {
  final Map<String, dynamic> doctor;

  const BookDoctorAppointmentPage({
    super.key,
    required this.doctor,
  });

  @override
  State<BookDoctorAppointmentPage> createState() =>
      _BookDoctorAppointmentPageState();
}

class _BookDoctorAppointmentPageState
    extends State<BookDoctorAppointmentPage> {
  final ApiClient _api = ApiClient();
  final TextEditingController _notesCtrl = TextEditingController();
  final TextEditingController _titleCtrl =
      TextEditingController(text: 'Doctor Consultation');

  DateTime? _selectedDate;
  int? _selectedSlotId;
  bool _saving = false;
  List<Map<String, dynamic>> _availableSlots = [];
  bool _loadingSlots = false;

  @override
  void initState() {
    super.initState();
    final recommended = DateTime.now().add(const Duration(hours: 1));
    _selectedDate = DateTime(recommended.year, recommended.month, recommended.day);
    // Load slots for initial selected date
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_selectedDate != null) _loadSlotsForDate(_selectedDate!);
    });
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    _titleCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: now,
      lastDate: DateTime(now.year + 2),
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
      // Load available slots for the selected date
      _loadSlotsForDate(picked);
    }
  }

  Future<void> _loadSlotsForDate(DateTime date) async {
    // The backend DoctorTimeSlot.doctor FK references the User id, which is
    // available on the doctor object under the `user` key. Use that when
    // requesting public time slots.
    final doctorId = widget.doctor['user'] as int?;
    if (doctorId == null) return;

    setState(() {
      _loadingSlots = true;
      _availableSlots = [];
    });

    try {
        final startDate = '${date.year.toString().padLeft(4, "0")}-'
          '${date.month.toString().padLeft(2, "0")}-'
          '${date.day.toString().padLeft(2, "0")}';

      final slots = await _api.getDoctorTimeSlots(doctorId: doctorId, startDate: startDate, endDate: startDate);
      if (mounted) {
        setState(() {
          // Create a modifiable copy of the list to allow removeWhere operations
          _availableSlots = List<Map<String, dynamic>>.from(slots);
        });
      }
    } catch (e) {
      if (mounted) {
        showErrorSnackBar(context, 'Could not load available slots: $e');
      }
    } finally {
      if (mounted) setState(() => _loadingSlots = false);
    }
  }


  Future<void> _bookAppointment() async {
    final slotId = _selectedSlotId;
    if (slotId == null) {
      showErrorSnackBar(context, 'Please select one of the available slots.');
      return;
    }

    // Find the selected slot details
    final slotIndex = _availableSlots.indexWhere((s) => (s['id'] as int?) == slotId);
    if (slotIndex == -1) {
      showErrorSnackBar(context, 'Selected slot is no longer available.');
      return;
    }
    final slot = _availableSlots[slotIndex];

    final date = DateTime.tryParse(slot['date'] as String? ?? '');
    final parts = (slot['start_time'] as String? ?? '').split(':');
    final hour = parts.isNotEmpty ? int.tryParse(parts[0]) ?? 0 : 0;
    final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    final start = DateTime(
      date!.year,
      date.month,
      date.day,
      hour,
      minute,
    );

    final now = DateTime.now();
    final earliestAllowed = now.add(const Duration(minutes: 10));
    final recommended = now.add(const Duration(hours: 1));

    if (start.isBefore(earliestAllowed)) {
      showErrorSnackBar(
          context, 'Please choose a time at least 10 minutes from now.');
      return;
    }

    if (start.isBefore(recommended)) {
      final confirm = await _confirmEarlySession(start, recommended);
      if (confirm != true) {
        return;
      }
    }

    setState(() => _saving = true);
    try {
        // Get doctor's id and name for the session
          final doctorId = widget.doctor['user'] as int?;
          final doctorName = (widget.doctor['full_name'] as String?)?.trim() ??
          (widget.doctor['username'] as String?)?.trim() ??
          'Doctor';
          
          // Ensure doctorName is not empty
          if (doctorName.isEmpty) {
            showErrorSnackBar(context, 'Doctor name is required');
            setState(() => _saving = false);
            return;
          }

      // Create session with doctor name (using counsellor_name field for compatibility)
      final session = await _api.createUpcomingSession(
        title: _titleCtrl.text.trim().isEmpty
            ? 'Doctor Consultation'
            : _titleCtrl.text.trim(),
        sessionType: SessionType.oneOnOne, // One-on-one session for doctor consultations
        startTime: start,
        counsellorName: doctorName, // Using this field to store doctor name
        doctorId: doctorId,
        notes: _notesCtrl.text.trim().isNotEmpty ? _notesCtrl.text.trim() : null,
      );

      if (!mounted) return;

      // Mark selected doctor slot as booked (set is_available=false)
      if (_selectedSlotId != null) {
        try {
          await _api.bookDoctorTimeSlot(_selectedSlotId!);
          // remove the booked slot locally so UI updates
          if (mounted) {
            setState(() {
              _availableSlots.removeWhere((s) => (s['id'] as int?) == _selectedSlotId);
            });
          }
        } catch (e) {
          // Non-fatal: notify user but continue
          if (mounted) showErrorSnackBar(context, 'Warning: could not update doctor slot: $e');
        }
      }

      final formatted = DateFormat('dd MMM yyyy • h:mm a')
          .format(session.startTime.toLocal());

      showSuccessSnackBar(context, 'Appointment booked for $formatted');
      Navigator.pop(context, session);
    } catch (error) {
      if (!mounted) return;
      
      // Check if error indicates slot is already booked
      final errorStr = error.toString().toLowerCase();
      if (errorStr.contains('already booked') || 
          errorStr.contains('unique') ||
          errorStr.contains('non_field_errors')) {
        // Slot is already booked - refresh available slots and show message
        showErrorSnackBar(
          context, 
          'This time slot is already booked. Please select another available time.'
        );
        // Refresh available slots to remove the booked one
        if (_selectedDate != null) {
          _loadSlotsForDate(_selectedDate!);
        }
        // Clear selected slot
        setState(() {
          _selectedSlotId = null;
        });
      } else {
        showErrorSnackBar(context, 'Could not book appointment: $error');
      }
      setState(() => _saving = false);
    }
  }

  Future<bool?> _confirmEarlySession(DateTime start, DateTime recommended) {
    final formatter = DateFormat('dd MMM, h:mm a');
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Schedule earlier than recommended?'),
        content: Text(
          'We usually suggest booking at least 1 hour ahead. '
          'You selected ${formatter.format(start.toLocal())}, which is sooner than the suggested '
          '${formatter.format(recommended.toLocal())}. Proceed anyway?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Pick another time'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Schedule anyway'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final doctorName = widget.doctor['full_name'] as String? ??
        widget.doctor['username'] as String? ??
        'Dr. Unknown';
    final specialization = widget.doctor['specialization'] as String? ?? 'General';
    final experience = widget.doctor['experience_years'] as int? ?? 0;
    // Handle rating - can be String or num from backend
    double rating = 0.0;
    final ratingValue = widget.doctor['rating'];
    if (ratingValue != null) {
      if (ratingValue is num) {
        rating = ratingValue.toDouble();
      } else if (ratingValue is String) {
        rating = double.tryParse(ratingValue) ?? 0.0;
      }
    }

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text('Book Appointment'),
        backgroundColor: const Color(0xFF8B5FBF),
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Doctor Info Card
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 32,
                        backgroundColor: const Color(0xFF8B5FBF).withOpacity(0.1),
                        child: Text(
                          doctorName
                              .split(' ')
                              .map((e) => e.isNotEmpty ? e[0] : '')
                              .join(),
                          style: const TextStyle(
                            color: Color(0xFF8B5FBF),
                            fontWeight: FontWeight.bold,
                            fontSize: 20,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              doctorName,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              specialization,
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey.shade700,
                              ),
                            ),
                            if (experience > 0)
                              Text(
                                '$experience+ years experience',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            if (rating > 0)
                              Row(
                                children: [
                                  ...List.generate(5, (index) {
                                    return Icon(
                                      index < rating.round() ? Icons.star : Icons.star_border,
                                      size: 14,
                                      color: Colors.amber,
                                    );
                                  }),
                                  const SizedBox(width: 4),
                                  Text(
                                    rating.toStringAsFixed(1),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Schedule your appointment',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: const Color(0xFF8B5FBF),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Choose a convenient date and time for your consultation.',
                style: theme.textTheme.bodyMedium?.copyWith(color: Colors.grey.shade700),
              ),
              const SizedBox(height: 24),
              _FormCard(
                children: [
                  _InputLabel(title: 'Appointment title'),
                  TextField(
                    controller: _titleCtrl,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      hintText: 'Doctor Consultation',
                    ),
                  ),
                  const SizedBox(height: 20),
                  _InputLabel(title: 'Date'),
                  _SelectorButton(
                    label: _selectedDate != null ? _formatDate(_selectedDate!) : 'Select date',
                    icon: Icons.calendar_today,
                    onPressed: _pickDate,
                  ),
                  const SizedBox(height: 12),
                  // Available slots for selected date
                  if (_loadingSlots) const Center(child: CircularProgressIndicator()),
                  if (!_loadingSlots && _availableSlots.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text('Available slots', style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _availableSlots.map((slot) {
                        final startTime = slot['start_time'] as String? ?? '';
                        final slotId = slot['id'] as int?;
                        final durationMinutes = slot['session_duration_minutes'] as int? ?? 30;
                        // parse HH:MM:SS
                        final parts = startTime.split(':');
                        int hour = 0, minute = 0;
                        if (parts.length >= 2) {
                          hour = int.tryParse(parts[0]) ?? 0;
                          minute = int.tryParse(parts[1]) ?? 0;
                        }
                        final label = TimeOfDay(hour: hour, minute: minute).format(context);
                        return ChoiceChip(
                          label: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(label),
                              Text(
                                '$durationMinutes min',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: (_selectedSlotId != null && _selectedSlotId == slotId)
                                      ? Colors.white.withOpacity(0.9)
                                      : Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                          selected: _selectedSlotId != null && _selectedSlotId == slotId,
                          onSelected: (sel) {
                            if (sel) {
                              setState(() {
                                _selectedDate = DateTime.parse(slot['date']);
                                _selectedSlotId = slotId;
                              });
                            } else {
                              setState(() {
                                _selectedSlotId = null;
                              });
                            }
                          },
                        );
                      }).toList(growable: false),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (!_loadingSlots && _availableSlots.isEmpty) ...[
                    const SizedBox(height: 8),
                    Text('No available slots for the selected date. Please pick another date.', style: theme.textTheme.bodyMedium?.copyWith(color: Colors.redAccent)),
                    const SizedBox(height: 12),
                  ],
                  const SizedBox(height: 20),
                  const SizedBox(height: 6),
                  Text(
                    'Tip: Appointments are best scheduled at least 1 hour ahead, but you can still start as soon as 10 minutes from now.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 20),
                  _InputLabel(title: 'Notes (optional)'),
                  TextField(
                    controller: _notesCtrl,
                    minLines: 3,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      hintText: 'Any specific concerns or information for the doctor',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saving ? null : _bookAppointment,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF8B5FBF),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: _saving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Book Appointment',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year.toString()}';
  }
}

class _FormCard extends StatelessWidget {
  const _FormCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }
}

class _InputLabel extends StatelessWidget {
  const _InputLabel({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: Colors.grey.shade800,
          ),
    );
  }
}

class _SelectorButton extends StatelessWidget {
  const _SelectorButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF8B5FBF).withOpacity(0.08),
        foregroundColor: const Color(0xFF8B5FBF),
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
          Icon(icon),
        ],
      ),
    );
  }
}