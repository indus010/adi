import 'package:flutter/material.dart';

/// Dialog for rating a completed session
/// Shows 1-5 star rating and optional feedback text
class RatingDialog extends StatefulWidget {
  final int sessionId;
  final String sessionType; // 'chat' or 'call'
  final Future<void> Function(int rating, String feedback) onSubmit;

  const RatingDialog({
    super.key,
    required this.sessionId,
    required this.sessionType,
    required this.onSubmit,
  });

  @override
  State<RatingDialog> createState() => _RatingDialogState();
}

class _RatingDialogState extends State<RatingDialog> {
  int _rating = 0;
  final TextEditingController _feedbackController = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _feedbackController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: 340,
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
            const Text(
              'Rate Your Session',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'How was your session?',
              style: TextStyle(
                fontSize: 16,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 20),

            // Star rating
            Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  return GestureDetector(
                    onTap: _submitting
                        ? null
                        : () {
                            setState(() {
                              _rating = index + 1;
                            });
                          },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Icon(
                        index < _rating ? Icons.star : Icons.star_border,
                        color: Colors.amber,
                        size: 40,
                      ),
                    ),
                  );
                }),
              ),
            ),

            const SizedBox(height: 24),

            // Feedback text field with character counter
            Stack(
              children: [
                TextField(
                  controller: _feedbackController,
                  decoration: InputDecoration(
                    hintText: 'Share your feedback (optional)',
                    hintStyle: const TextStyle(color: Colors.grey),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Colors.grey),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Colors.grey),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Colors.blue),
                    ),
                    contentPadding: const EdgeInsets.only(
                        left: 12, right: 12, top: 12, bottom: 32),
                    filled: true,
                    fillColor: Colors.white,
                    counterText: '', // Hide default counter
                  ),
                  maxLines: 3,
                  maxLength: 500,
                  enabled: !_submitting,
                  onChanged: (_) => setState(() {}),
                ),
                Positioned(
                  bottom: 8,
                  right: 12,
                  child: Text(
                    '${_feedbackController.text.length}/500',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Action buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _submitting
                      ? null
                      : () {
                          // Return false to indicate rating was skipped
                          Navigator.pop(context, false);
                        },
                  child: const Text(
                    'Skip',
                    style: TextStyle(
                      color: Colors.blue,
                      fontSize: 16,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: _rating > 0 && !_submitting
                      ? () async {
                          setState(() => _submitting = true);
                          try {
                            await widget.onSubmit(
                                _rating, _feedbackController.text.trim());
                            if (context.mounted) {
                              // Return true to indicate rating was submitted successfully
                              Navigator.pop(context, true);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Thank you for your feedback!'),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            }
                          } catch (e) {
                            setState(() => _submitting = false);
                            if (context.mounted) {
                              // Handle "already rated" error gracefully - treat as success
                              final errorMessage = e.toString().toLowerCase();
                              if (errorMessage.contains('already rated') || 
                                  errorMessage.contains('you have already rated')) {
                                // Rating was already submitted, close dialog and return true
                                Navigator.pop(context, true);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Thank you for your feedback!'),
                                    backgroundColor: Colors.green,
                                  ),
                                );
                              } else {
                                // Keep dialog open on error so user can retry
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Error submitting rating: $e'),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            }
                          }
                        }
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _rating > 0 && !_submitting
                        ? Colors.blue
                        : Colors.grey[300],
                    foregroundColor: _rating > 0 && !_submitting
                        ? Colors.white
                        : Colors.grey[600],
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: _submitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Text(
                          'Submit',
                          style: TextStyle(fontSize: 16),
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
    );
  }
}
