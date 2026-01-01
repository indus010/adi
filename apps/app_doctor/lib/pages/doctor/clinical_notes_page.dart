import 'package:flutter/material.dart';
import 'package:demo/services/doctor_api_service.dart';
import 'package:intl/intl.dart';

class ClinicalNotesPage extends StatefulWidget {
  final String patientName;
  final int? patientId;
  final int? consultId;
  final DoctorApiService? apiService;

  const ClinicalNotesPage({
    super.key,
    required this.patientName,
    this.patientId,
    this.consultId,
    this.apiService,
  });

  @override
  State<ClinicalNotesPage> createState() => _ClinicalNotesPageState();
}

class _ClinicalNotesPageState extends State<ClinicalNotesPage> {
  final _noteCtrl = TextEditingController();
  final _titleCtrl = TextEditingController();
  final _suggestionsCtrl = TextEditingController();
  final _dietCareCtrl = TextEditingController();
  final _activityExerciseCtrl = TextEditingController();
  bool _isSaving = false;
  bool _isLoading = true;
  List<Map<String, dynamic>> _notes = [];

  @override
  void initState() {
    super.initState();
    _loadNotes();
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    _titleCtrl.dispose();
    _suggestionsCtrl.dispose();
    _dietCareCtrl.dispose();
    _activityExerciseCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadNotes() async {
    setState(() => _isLoading = true);
    
    if (widget.apiService != null && widget.apiService!.isAuthenticated && widget.patientId != null) {
      try {
        // Load patient-specific clinical notes
        final notes = await widget.apiService!.getClinicalNotes(
          patientId: widget.patientId,
          consultId: widget.consultId,
        );
        
        setState(() {
          _notes = notes;
          _isLoading = false;
        });
      } catch (e) {
        print('[ClinicalNotesPage] Error loading notes: $e');
        setState(() {
          _notes = [];
          _isLoading = false;
        });
      }
    } else {
      setState(() {
        _notes = [];
        _isLoading = false;
      });
    }
  }

  String _getISTDateTime() {
    final now = DateTime.now().toUtc();
    final istNow = now.add(const Duration(hours: 5, minutes: 30));
    final dateFormat = DateFormat('dd MMM yyyy, hh:mm a');
    return dateFormat.format(istNow);
  }

  String _formatISTDateTime(String? dateTimeString) {
    if (dateTimeString == null || dateTimeString.isEmpty) {
      return _getISTDateTime();
    }
    try {
      final dateTime = DateTime.parse(dateTimeString);
      final utcDateTime = dateTime.isUtc ? dateTime : dateTime.toUtc();
      final istDateTime = utcDateTime.add(const Duration(hours: 5, minutes: 30));
      final dateFormat = DateFormat('dd MMM yyyy, hh:mm a');
      return dateFormat.format(istDateTime);
    } catch (e) {
      return _getISTDateTime();
    }
  }

  Future<void> _saveNote() async {
    final title = _titleCtrl.text.trim();
    final text = _noteCtrl.text.trim();
    
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter clinical notes')),
      );
      return;
    }
    
    if (widget.patientId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Patient ID is required to save clinical notes'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    
    setState(() => _isSaving = true);
    
    if (widget.apiService != null && widget.apiService!.isAuthenticated) {
      try {
        await widget.apiService!.createClinicalNote(
          patientId: widget.patientId!,
          consultId: widget.consultId,
          title: title.isNotEmpty ? title : null,
          noteText: text,
          suggestions: _suggestionsCtrl.text.trim().isNotEmpty ? _suggestionsCtrl.text.trim() : null,
          dietCare: _dietCareCtrl.text.trim().isNotEmpty ? _dietCareCtrl.text.trim() : null,
          activityExercise: _activityExerciseCtrl.text.trim().isNotEmpty ? _activityExerciseCtrl.text.trim() : null,
        );
        
        if (mounted) {
          setState(() => _isSaving = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Clinical notes saved successfully'),
              backgroundColor: Colors.green,
            ),
          );
          
          // Clear form
          _titleCtrl.clear();
          _noteCtrl.clear();
          _suggestionsCtrl.clear();
          _dietCareCtrl.clear();
          _activityExerciseCtrl.clear();
          
          // Reload notes
          await _loadNotes();
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isSaving = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to save clinical notes: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } else {
      // Demo mode - save locally
      if (mounted) {
        setState(() {
          _isSaving = false;
          _notes.insert(0, {
            'id': DateTime.now().millisecondsSinceEpoch,
            'title': title,
            'note_text': text,
            'suggestions': _suggestionsCtrl.text.trim(),
            'diet_care': _dietCareCtrl.text.trim(),
            'activity_exercise': _activityExerciseCtrl.text.trim(),
            'created_at': DateTime.now().toIso8601String(),
          });
          _titleCtrl.clear();
          _noteCtrl.clear();
          _suggestionsCtrl.clear();
          _dietCareCtrl.clear();
          _activityExerciseCtrl.clear();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Clinical notes saved (demo mode)'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Clinical Notes - ${widget.patientName}'),
        elevation: 0,
      ),
      body: Column(
        children: [
          // Input section - made scrollable
          Flexible(
            child: SingleChildScrollView(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(10),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                TextField(
                  controller: _titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Note Title (Optional)',
                    hintText: 'e.g., Follow-up, Diagnosis, Treatment Plan',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _noteCtrl,
                  maxLines: 6,
                  decoration: const InputDecoration(
                    labelText: 'Clinical Notes *',
                    hintText: 'Enter your clinical observations, diagnosis, treatment plan, etc.',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _suggestionsCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Suggestions (Optional)',
                    hintText: 'Enter any suggestions or recommendations for the patient',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _dietCareCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Diet Care (Optional)',
                    hintText: 'What to eat or avoid - dietary recommendations',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _activityExerciseCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Activity/Exercise (Optional)',
                    hintText: 'Recommended activities or exercises to do',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, size: 16, color: Colors.blue.shade700),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Patient: ${widget.patientName}${widget.consultId != null ? ' | Consult: ${widget.consultId}' : ''}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.blue.shade900,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _isSaving ? null : _saveNote,
                    child: _isSaving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Save Clinical Notes'),
                  ),
                ),
                  ],
                ),
              ),
            ),
          ),
          
          // Notes list section
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _notes.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.note_outlined, size: 64, color: Colors.grey.shade400),
                            const SizedBox(height: 16),
                            Text(
                              'No clinical notes yet',
                              style: TextStyle(fontSize: 18, color: Colors.grey.shade600),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Add your first clinical note above',
                              style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: _notes.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final note = _notes[index];
                          final noteText = note['note_text'] as String? ?? '';
                          final suggestions = note['suggestions'] as String? ?? '';
                          final dietCare = note['diet_care'] as String? ?? '';
                          final activityExercise = note['activity_exercise'] as String? ?? '';
                          final createdAt = note['created_at'] as String?;
                          
                          return Card(
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(color: Colors.grey.shade200),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(Icons.medical_services_outlined, 
                                           size: 20, 
                                           color: Colors.blue.shade700),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          _formatISTDateTime(createdAt),
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey.shade600,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    noteText,
                                    style: const TextStyle(fontSize: 14),
                                  ),
                                  if (suggestions.isNotEmpty || dietCare.isNotEmpty || activityExercise.isNotEmpty) ...[
                                    const SizedBox(height: 12),
                                  ],
                                  if (suggestions.isNotEmpty) ...[
                                    _buildSection('Suggestions', suggestions, Icons.lightbulb_outline, Colors.amber),
                                    const SizedBox(height: 8),
                                  ],
                                  if (dietCare.isNotEmpty) ...[
                                    _buildSection('Diet Care', dietCare, Icons.restaurant_outlined, Colors.green),
                                    const SizedBox(height: 8),
                                  ],
                                  if (activityExercise.isNotEmpty) ...[
                                    _buildSection('Activity/Exercise', activityExercise, Icons.fitness_center_outlined, Colors.orange),
                                  ],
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

  Widget _buildSection(String title, String content, IconData icon, MaterialColor color) {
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
}