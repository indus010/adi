import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:common/api/api_client.dart';

class InsightsReportsPage extends StatefulWidget {
  const InsightsReportsPage({super.key});

  @override
  State<InsightsReportsPage> createState() => _InsightsReportsPageState();
}

class _InsightsReportsPageState extends State<InsightsReportsPage> {
  final ApiClient _api = ApiClient();
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _prescriptions = [];
  List<Map<String, dynamic>> _clinicalNotes = [];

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
      final prescriptions = await _api.getUserPrescriptions();
      final clinicalNotes = await _api.getUserClinicalNotes();
      
      if (!mounted) return;
      setState(() {
        _prescriptions = prescriptions;
        _clinicalNotes = clinicalNotes;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load data: $e';
        _loading = false;
      });
    }
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return '—';
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('dd MMM yyyy, hh:mm a').format(date);
    } catch (e) {
      return dateStr;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Insights & Reports'),
        backgroundColor: const Color(0xFF234A7D),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 2,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, size: 64, color: Colors.red.shade300),
                      const SizedBox(height: 16),
                      Text(
                        _error!,
                        style: const TextStyle(fontSize: 16, color: Colors.red),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadData,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadData,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildClinicalNotesCard(),
                        const SizedBox(height: 20),
                        _buildPrescriptionsCard(),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildClinicalNotesCard() {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      color: const Color(0xFFF5F9FF),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.medical_services, size: 40, color: const Color(0xFF234A7D)),
                const SizedBox(width: 12),
                const Text(
                  'Clinical Notes',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_clinicalNotes.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: Text(
                    'No clinical notes available',
                    style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
                  ),
                ),
              )
            else
              ..._clinicalNotes.map((note) {
                final noteText = note['note_text'] as String? ?? '';
                final title = note['title'] as String? ?? '';
                final suggestions = note['suggestions'] as String? ?? '';
                final dietCare = note['diet_care'] as String? ?? '';
                final activityExercise = note['activity_exercise'] as String? ?? '';
                final createdAt = note['created_at'] as String?;
                final doctorName = note['doctor_username'] as String? ?? 'Doctor';

                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title.isNotEmpty ? title : 'Clinical Note',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            _formatDate(createdAt),
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'By: $doctorName',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                      if (noteText.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(
                          noteText,
                          style: const TextStyle(fontSize: 14),
                        ),
                      ],
                      if (suggestions.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        _buildNoteSection('Suggestions', suggestions, Icons.lightbulb_outline, Colors.amber),
                      ],
                      if (dietCare.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        _buildNoteSection('Diet Care', dietCare, Icons.restaurant_outlined, Colors.green),
                      ],
                      if (activityExercise.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        _buildNoteSection('Activity/Exercise', activityExercise, Icons.fitness_center_outlined, Colors.orange),
                      ],
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildPrescriptionsCard() {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.medication, size: 40, color: const Color(0xFF234A7D)),
                const SizedBox(width: 12),
                const Text(
                  'Medical Prescriptions',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_prescriptions.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: Text(
                    'No prescriptions available',
                    style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
                  ),
                ),
              )
            else
              ..._prescriptions.map((presc) {
                final medication = presc['medication'] as String? ?? '';
                final strength = presc['strength'] as String? ?? '';
                final frequency = presc['frequency'] as String? ?? '';
                final duration = presc['duration'] as String? ?? '';
                final instructions = presc['instructions'] as String? ?? '';
                final prescriptionType = presc['prescription_type'] as String? ?? 'new';
                final createdAt = presc['created_at'] as String?;
                final doctorName = presc['doctor_username'] as String? ?? 'Doctor';

                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F9FF),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              medication.isNotEmpty ? medication : 'Prescription',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF234A7D).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              prescriptionType == 'new' ? 'New' : prescriptionType == 'refill' ? 'Refill' : 'Historical',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF234A7D),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'By: $doctorName • ${_formatDate(createdAt)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                      if (strength.isNotEmpty || frequency.isNotEmpty || duration.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        if (strength.isNotEmpty)
                          _buildPrescriptionDetail('Strength', strength),
                        if (frequency.isNotEmpty)
                          _buildPrescriptionDetail('Frequency', frequency),
                        if (duration.isNotEmpty)
                          _buildPrescriptionDetail('Duration', duration),
                      ],
                      if (instructions.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Instructions:',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                instructions,
                                style: const TextStyle(fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildNoteSection(String title, String content, IconData icon, MaterialColor color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: color.shade700),
              const SizedBox(width: 6),
              Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: color.shade900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            content,
            style: const TextStyle(fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildPrescriptionDetail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}