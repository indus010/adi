import 'package:flutter/material.dart';
import 'package:demo/services/doctor_api_service.dart';
import 'package:intl/intl.dart';

class AddNotePage extends StatefulWidget {
  final List<Map<String, dynamic>> existingNotes;
  final DoctorApiService? apiService;
  final Map<String, dynamic>? noteToEdit; // For editing existing note

  const AddNotePage({
    super.key,
    this.existingNotes = const [],
    this.apiService,
    this.noteToEdit,
  });

  @override
  State<AddNotePage> createState() => _AddNotePageState();
}

class _AddNotePageState extends State<AddNotePage> {
  final _noteCtrl = TextEditingController();
  bool _isSaving = false;
  bool _isPinned = false;
  List<Map<String, dynamic>> _notes = [];

  @override
  void initState() {
    super.initState();
    _notes = List.from(widget.existingNotes);
    
    // If editing, populate fields
    if (widget.noteToEdit != null) {
      _noteCtrl.text = widget.noteToEdit!['note_text'] as String? ?? '';
      _isPinned = widget.noteToEdit!['is_pinned'] as bool? ?? false;
    }
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  // Get current date and time in IST (Indian Standard Time - UTC+5:30)
  String _getISTDateTime() {
    // Always use UTC and add 5:30 hours for IST
    final now = DateTime.now().toUtc();
    final istNow = now.add(const Duration(hours: 5, minutes: 30));
    final dateFormat = DateFormat('dd MMM yyyy, hh:mm a');
    return dateFormat.format(istNow);
  }

  Future<void> _save() async {
    final text = _noteCtrl.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a note')),
      );
      return;
    }
    
    setState(() => _isSaving = true);
    
    // Check if backend is available
    final isBackendAvailable = await DoctorApiService.checkBackendHealth();
    
    // If editing an existing note
    if (widget.noteToEdit != null && widget.noteToEdit!['id'] != null) {
      if (widget.apiService != null && widget.apiService!.isAuthenticated && isBackendAvailable) {
        try {
          final noteId = widget.noteToEdit!['id'] as int;
          await widget.apiService!.updateNote(
            id: noteId,
            noteText: text,
            isPinned: _isPinned,
          );
          
          if (mounted) {
            setState(() => _isSaving = false);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Note updated successfully'),
                backgroundColor: Colors.green,
                duration: Duration(seconds: 3),
              ),
            );
            await Future.delayed(const Duration(milliseconds: 500));
            if (mounted) {
              Navigator.pop(context, {'saved': true});
            }
          }
        } catch (e) {
          if (mounted) {
            setState(() => _isSaving = false);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Failed to update note: $e'),
                backgroundColor: Colors.red,
                duration: const Duration(seconds: 5),
              ),
            );
          }
        }
      } else {
        // Demo mode - update locally
        if (mounted) {
          setState(() => _isSaving = false);
          final noteId = widget.noteToEdit!['id'];
          final index = _notes.indexWhere((n) => n['id'] == noteId);
          if (index != -1) {
            setState(() {
              _notes[index] = {
                ..._notes[index],
                'note_text': text,
                'is_pinned': _isPinned,
                'updated_at': DateTime.now().toIso8601String(),
              };
            });
          }
          Navigator.pop(context, {'note': text, 'isPinned': _isPinned});
        }
      }
      return;
    }
    
    // If API service is available and user is authenticated, save to backend
    if (widget.apiService != null && widget.apiService!.isAuthenticated && isBackendAvailable) {
      try {
        print('[AddNotePage] Attempting to save note to backend...');
        print('[AddNotePage] Note text: ${text.substring(0, text.length > 50 ? 50 : text.length)}...');
        print('[AddNotePage] Is pinned: $_isPinned');
        
        final result = await widget.apiService!.createNote(
          noteText: text,
          isPinned: _isPinned,
        );
        
        print('[AddNotePage] ✓ Note saved successfully! ID: ${result['id']}');
        
        if (mounted) {
          setState(() => _isSaving = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Note saved successfully to database (ID: ${result['id']})'),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 3),
            ),
          );
          await Future.delayed(const Duration(milliseconds: 500));
          if (mounted) {
            Navigator.pop(context, {'saved': true});
          }
        }
      } catch (e) {
        print('[AddNotePage] âŒ Error saving note: $e');
        if (mounted) {
          setState(() => _isSaving = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to save note: $e'),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 5),
            ),
          );
        }
      }
    } else {
      // Fallback to local storage (demo mode)
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Backend not available. Note saved locally (demo mode).'),
            backgroundColor: Colors.orange,
          ),
        );
        await Future.delayed(const Duration(milliseconds: 500));
        if (mounted) {
          Navigator.pop(context, {
            'note': text,
            'isPinned': _isPinned,
          });
        }
      }
    }
  }

  Future<void> _editNote(Map<String, dynamic> note) async {
    final result = await Navigator.push<Map<String, dynamic>?>(
      context,
      MaterialPageRoute(
        builder: (_) => AddNotePage(
          existingNotes: _notes,
          apiService: widget.apiService,
          noteToEdit: note,
        ),
      ),
    );
    
    if (result != null && result.containsKey('saved') && mounted) {
      // Reload notes if saved
      if (widget.apiService != null && widget.apiService!.isAuthenticated) {
        try {
          final notes = await widget.apiService!.getNotes();
          setState(() {
            _notes = notes;
          });
        } catch (e) {
          // Ignore errors, notes will refresh on next page load
        }
      }
    }
  }

  String _formatISTDateTime(String? dateTimeString) {
    if (dateTimeString == null || dateTimeString.isEmpty) {
      return _getISTDateTime();
    }
    try {
      final dateTime = DateTime.parse(dateTimeString);
      // If already in UTC, add 5:30 for IST. If in local time, convert to UTC first
      final utcDateTime = dateTime.isUtc ? dateTime : dateTime.toUtc();
      final istDateTime = utcDateTime.add(const Duration(hours: 5, minutes: 30));
      final dateFormat = DateFormat('dd MMM yyyy, hh:mm a');
      return dateFormat.format(istDateTime);
    } catch (e) {
      return _getISTDateTime();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.noteToEdit != null;
    
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit note' : 'Add quick note'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Save a private note for yourself (clinic reminders, patterns, etc.).'),
            const SizedBox(height: 12),
            TextField(
              controller: _noteCtrl,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'Type your note here...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            // Display current date and time in IST
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Row(
                children: [
                  Icon(Icons.access_time, size: 16, color: Colors.grey.shade700),
                  const SizedBox(width: 8),
                  Text(
                    'Date & Time (IST): ${_getISTDateTime()}',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade700,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            CheckboxListTile(
              title: const Text('Pin this note'),
              value: _isPinned,
              onChanged: (value) => setState(() => _isPinned = value ?? false),
            ),
            const SizedBox(height: 20),
            if (_notes.isNotEmpty) ...[
              const Text('Saved notes', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  itemCount: _notes.length,
                  itemBuilder: (context, index) {
                    final note = _notes[index];
                    final noteText = note['note_text'] as String? ?? '';
                    final createdAt = note['created_at'] as String?;
                    final isPinned = note['is_pinned'] as bool? ?? false;
                    final noteId = note['id'];
                    
                    return Card(
                      elevation: 0,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: const Color(0xFFF3F0FF),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      child: ListTile(
                        leading: isPinned
                            ? const Icon(Icons.push_pin, size: 20, color: Colors.orange)
                            : null,
                        title: Text(
                          noteText,
                          style: const TextStyle(fontSize: 13),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            _formatISTDateTime(createdAt),
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.edit, size: 20),
                          onPressed: () => _editNote(note),
                          tooltip: 'Edit note',
                        ),
                        isThreeLine: false,
                      ),
                    );
                  },
                ),
              ),
            ],
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _isSaving ? null : _save,
                child: _isSaving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(isEditing ? 'Update note' : 'Save note'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}