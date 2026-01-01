import 'package:flutter/material.dart';
import '../../services/doctor_api_service.dart';

class NewFollowUpPage extends StatefulWidget {
  /// consults: list of maps each containing at least `id` (consult id),
  /// `patient_id` and `patient_name` so doctor can pick a consult to schedule follow-up for.
  const NewFollowUpPage({super.key, this.consults = const []});

  final List<Map<String, dynamic>> consults;

  @override
  State<NewFollowUpPage> createState() => _NewFollowUpPageState();
}

class _NewFollowUpPageState extends State<NewFollowUpPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _reasonCtrl = TextEditingController();
  DateTime? _selectedDate = DateTime.now().add(const Duration(days: 7));
  int? _selectedConsultId;
  int? _selectedPatientId;
  List<Map<String, dynamic>> _localConsults = [];

  @override
  void initState() {
    super.initState();
    // If no consults were passed from parent, try to fetch today's consults
    if (widget.consults.isEmpty) {
      _fetchTodayConsults();
    }
  }

  Future<void> _fetchTodayConsults() async {
    try {
      final api = DoctorApiService();
      await api.initialize();
      // This will return [] in demo mode or when not authenticated
      final appointments = await api.getAppointments(status: 'today');
      if (mounted && appointments.isNotEmpty) {
        setState(() {
          _localConsults = appointments.map((a) {
            return {
              'id': a['id'] ?? a['appointment_id'] ?? a['pk'] ?? '',
              'patient_id': a['patient'] ?? a['patient_id'] ?? a['patientId'],
              'patient_name':
                  a['patient_name'] ?? a['patient'] ?? a['patientName'] ?? '',
              'title': a['title'] ?? a['reason'] ?? '',
            };
          }).toList();
        });
      }
    } catch (e) {
      // ignore - leave _localConsults empty which will show name field for manual entry
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.pop(context, {
      'name': _nameCtrl.text.trim(),
      'reason': _reasonCtrl.text.trim(),
      'date': _selectedDate,
      'consult_id': _selectedConsultId,
      'patient_id': _selectedPatientId,
    });
  }

  @override
  Widget build(BuildContext context) {
    final consultSource = widget.consults.isNotEmpty
        ? widget.consults
        : _localConsults;

    return Scaffold(
      appBar: AppBar(title: const Text('Create follow-up')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Quickly schedule a follow-up reminder for a patient.',
              ),
              const SizedBox(height: 12),
              if (consultSource.isNotEmpty) ...[
                DropdownButtonFormField<int>(
                  decoration: const InputDecoration(
                    labelText: 'Pick consult',
                    prefixIcon: Icon(Icons.medical_services_outlined),
                  ),
                  items: consultSource.map((c) {
                    final id = (c['id'] is int)
                        ? c['id'] as int
                        : int.tryParse('${c['id']}') ?? 0;
                    final name =
                        c['patient_name'] ?? c['patient'] ?? 'Patient #$id';
                    final consultLabel = c['title'] ?? 'Consult #$id';
                    return DropdownMenuItem<int>(
                      value: id,
                      child: Text('$consultLabel – $name'),
                    );
                  }).toList(),
                  value: _selectedConsultId,
                  onChanged: (v) {
                    setState(() {
                      _selectedConsultId = v;
                      final found = consultSource.firstWhere((c) {
                        final id = (c['id'] is int)
                            ? c['id'] as int
                            : int.tryParse('${c['id']}') ?? 0;
                        return id == v;
                      }, orElse: () => {});
                      if (found.isNotEmpty) {
                        _selectedPatientId = (found['patient_id'] is int)
                            ? found['patient_id'] as int
                            : int.tryParse('${found['patient_id']}');
                        final pname =
                            found['patient_name'] ?? found['patient'] ?? '';
                        _nameCtrl.text = pname;
                      }
                    });
                  },
                ),
                const SizedBox(height: 8),
              ] else ...[
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Patient name',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _reasonCtrl,
                decoration: const InputDecoration(
                  labelText: 'Reason (eg. 2-week review)',
                  prefixIcon: Icon(Icons.notes_outlined),
                ),
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                    initialDate: _selectedDate ?? DateTime.now(),
                  );
                  if (picked != null) setState(() => _selectedDate = picked);
                },
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Follow-up date',
                    prefixIcon: Icon(Icons.event_outlined),
                  ),
                  child: Text(
                    _selectedDate == null
                        ? 'Select date'
                        : '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}',
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Save follow-up'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
