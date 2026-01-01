import 'package:flutter/material.dart';

class CreatePrescriptionPage extends StatefulWidget {
  final String patientName;
  final String consultId;
  final int? patientId;
  final List<Map<String, String>>? consults;
  final Map<String, int>? consultPatientMap;

  const CreatePrescriptionPage({
    super.key,
    required this.patientName,
    required this.consultId,
    this.patientId,
    this.consults,
    this.consultPatientMap,
  });

  @override
  State<CreatePrescriptionPage> createState() => _CreatePrescriptionPageState();
}

class _MedicationEntry {
  final TextEditingController medicationCtrl;
  final TextEditingController strengthCtrl;
  final TextEditingController frequencyCtrl;
  final TextEditingController durationCtrl;
  final TextEditingController instructionsCtrl;
  final int id;

  _MedicationEntry({required this.id})
      : medicationCtrl = TextEditingController(),
        strengthCtrl = TextEditingController(),
        frequencyCtrl = TextEditingController(),
        durationCtrl = TextEditingController(),
        instructionsCtrl = TextEditingController();

  void dispose() {
    medicationCtrl.dispose();
    strengthCtrl.dispose();
    frequencyCtrl.dispose();
    durationCtrl.dispose();
    instructionsCtrl.dispose();
  }

  Map<String, String> toMap() {
    return {
      'medication': medicationCtrl.text.trim(),
      'strength': strengthCtrl.text.trim(),
      'frequency': frequencyCtrl.text.trim(),
      'duration': durationCtrl.text.trim(),
      'instructions': instructionsCtrl.text.trim(),
    };
  }

  bool isValid() {
    return medicationCtrl.text.trim().isNotEmpty;
  }
}

class _CreatePrescriptionPageState extends State<CreatePrescriptionPage> {
  final List<_MedicationEntry> _medications = [];
  int _nextMedicationId = 1;
  String? _selectedConsultId;
  String _displayPatientName = '';

  @override
  void initState() {
    super.initState();
    _displayPatientName = widget.patientName;
    // Normalize consult id to string and ensure it's present in provided consults
    _selectedConsultId = widget.consultId.isNotEmpty ? widget.consultId : null;
    if (_selectedConsultId != null && (widget.consults ?? []).isNotEmpty) {
      final found = widget.consults!.any((c) => (c['id'] ?? '').toString() == _selectedConsultId);
      if (!found) _selectedConsultId = null;
    }
    // Start with one medication entry
    _addMedication();
  }

  @override
  void dispose() {
    for (final med in _medications) {
      med.dispose();
    }
    super.dispose();
  }

  void _addMedication() {
    setState(() {
      _medications.add(_MedicationEntry(id: _nextMedicationId++));
    });
  }

  void _removeMedication(int id) {
    setState(() {
      final index = _medications.indexWhere((m) => m.id == id);
      if (index != -1) {
        _medications[index].dispose();
        _medications.removeAt(index);
      }
    });
  }

  void _submit() {
    // Validate at least one medication is provided
    final validMedications = _medications.where((m) => m.isValid()).toList();
    if (validMedications.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter at least one medication name'))
      );
      return;
    }

    // Determine patient_id from selected consult if available, otherwise fall back
    int? patientId = widget.patientId;
    if (patientId == null && _selectedConsultId != null && widget.consultPatientMap != null) {
      patientId = widget.consultPatientMap![_selectedConsultId!];
    }

    // If consults are available, require selection
    if ((widget.consults ?? []).isNotEmpty) {
      if (_selectedConsultId == null || _selectedConsultId!.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a patient/consult from the dropdown'))
        );
        return;
      }
      
      // Ensure we have patient ID from selected consult
      if (patientId == null && widget.consultPatientMap != null) {
        patientId = widget.consultPatientMap![_selectedConsultId!];
      }
    }

    // Final check: patient ID is required
    if (patientId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to determine patient ID. Please select a consult/patient.'),
          backgroundColor: Colors.red,
        )
      );
      return;
    }

    // Return list of medications
    final medications = validMedications.map((m) => m.toMap()).toList();
    
    final data = {
      'consult_id': _selectedConsultId ?? widget.consultId,
      'patient_name': (_displayPatientName.isNotEmpty ? _displayPatientName : widget.patientName),
      'patient_id': patientId,
      'medications': medications,  // Changed to list
    };

    Navigator.pop(context, data);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Prescribe medication')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if ((widget.consults ?? []).isEmpty) ...[
              Card(
                color: Colors.orange.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.orange.shade700),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'No scheduled consults available. Please schedule a consult first or create prescription from an existing consult.',
                          style: TextStyle(color: Colors.orange.shade900),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            if ((widget.consults ?? []).isNotEmpty) ...[
              Builder(builder: (context) {
                // Build a unique list of consults keyed by string id
                final Map<String, Map<String, String>> unique = {};
                for (final c in widget.consults!) {
                  final key = (c['id'] ?? '').toString();
                  if (key.isEmpty) continue;
                  unique[key] = c.cast<String, String>();
                }

                final items = unique.entries
                    .map((e) => DropdownMenuItem<String>(
                          value: e.key,
                          child: Text(e.value['patientName'] ?? 'Unknown'),
                        ))
                    .toList();

                final currentValue = (_selectedConsultId != null && unique.containsKey(_selectedConsultId))
                    ? _selectedConsultId
                    : null;

                return Column(
                  children: [
                    DropdownButtonFormField<String>(
                      value: currentValue,
                      items: items,
                      onChanged: (val) {
                        if (val == null) return;
                        final sel = unique[val];
                        setState(() {
                          _selectedConsultId = val;
                          _displayPatientName = sel?['patientName'] ?? _displayPatientName;
                        });
                      },
                      decoration: const InputDecoration(
                        labelText: 'Select consult / patient *',
                        helperText: 'Required: Select a patient to create prescription',
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please select a patient';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
                );
              }),
            ],
            Card(
              child: ListTile(
                leading: const Icon(Icons.person_outline),
                title: Text(_displayPatientName.isNotEmpty ? _displayPatientName : (widget.patientName.isNotEmpty ? widget.patientName : 'Unknown')),
                subtitle: Text('Consult: ${_selectedConsultId ?? widget.consultId}'),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Medications',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                TextButton.icon(
                  onPressed: _addMedication,
                  icon: const Icon(Icons.add),
                  label: const Text('Add Medication'),
                  style: TextButton.styleFrom(
                    foregroundColor: Theme.of(context).primaryColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ..._medications.asMap().entries.map((entry) {
              final index = entry.key;
              final medication = entry.value;
              final isFirst = index == 0;
              
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Medication ${index + 1}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (!isFirst || _medications.length > 1)
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.red),
                              onPressed: () => _removeMedication(medication.id),
                              tooltip: 'Remove medication',
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: medication.medicationCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Medication *',
                          hintText: 'Enter medication name',
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: medication.strengthCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Strength (e.g. 500mg)',
                          hintText: 'Optional',
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: medication.frequencyCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Frequency (e.g. twice daily)',
                          hintText: 'Optional',
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: medication.durationCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Duration (e.g. 5 days)',
                          hintText: 'Optional',
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: medication.instructionsCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Instructions for patient',
                          hintText: 'Optional',
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _submit,
                    child: const Text('Create & add to history'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}