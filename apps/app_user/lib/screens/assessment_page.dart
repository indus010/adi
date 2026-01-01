import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import 'package:common/api/api_client.dart';
import 'package:common/widgets/widgets.dart';
import '../l10n/app_localizations.dart';
import '../widgets/localized_widget_mixin.dart';

class AIAssessmentPage extends StatefulWidget {
  const AIAssessmentPage({super.key});

  @override
  State<AIAssessmentPage> createState() => _AIAssessmentPageState();
}

class _AIAssessmentPageState extends State<AIAssessmentPage> with LocalizedWidgetMixin {
  final ApiClient _apiClient = ApiClient();
  final Random _random = Random();
  
  // Get localized questions based on current locale
  List<_AssessmentQuestion> _getLocalizedQuestions(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return [
      _AssessmentQuestion(
        text: l10n?.assessmentQ1 ?? 'How have you been feeling lately?',
        options: [
          l10n?.assessmentQ1O1 ?? 'Very low',
          l10n?.assessmentQ1O2 ?? 'Low',
          l10n?.assessmentQ1O3 ?? 'Neutral',
          l10n?.assessmentQ1O4 ?? 'Positive',
          l10n?.assessmentQ1O5 ?? 'Very positive',
        ],
      ),
      _AssessmentQuestion(
        text: l10n?.assessmentQ2 ?? 'How is your sleep quality?',
        options: [
          l10n?.assessmentQ2O1 ?? 'Poor',
          l10n?.assessmentQ2O2 ?? 'Fair',
          l10n?.assessmentQ2O3 ?? 'Average',
          l10n?.assessmentQ2O4 ?? 'Good',
          l10n?.assessmentQ2O5 ?? 'Excellent',
        ],
      ),
      _AssessmentQuestion(
        text: l10n?.assessmentQ3 ?? 'How often do you feel anxious?',
        options: [
          l10n?.assessmentQ3O1 ?? 'Rarely',
          l10n?.assessmentQ3O2 ?? 'Sometimes',
          l10n?.assessmentQ3O3 ?? 'Often',
          l10n?.assessmentQ3O4 ?? 'Very often',
          l10n?.assessmentQ3O5 ?? 'Always',
        ],
      ),
      _AssessmentQuestion(
        text: l10n?.assessmentQ4 ?? 'How energized do you feel during the day?',
        options: [
          l10n?.assessmentQ4O1 ?? 'Exhausted',
          l10n?.assessmentQ4O2 ?? 'Low',
          l10n?.assessmentQ4O3 ?? 'Moderate',
          l10n?.assessmentQ4O4 ?? 'Energized',
          l10n?.assessmentQ4O5 ?? 'Very energized',
        ],
      ),
      _AssessmentQuestion(
        text: l10n?.assessmentQ5 ?? 'How supported do you feel by people around you?',
        options: [
          l10n?.assessmentQ5O1 ?? 'Not at all',
          l10n?.assessmentQ5O2 ?? 'Rarely',
          l10n?.assessmentQ5O3 ?? 'Sometimes',
          l10n?.assessmentQ5O4 ?? 'Often',
          l10n?.assessmentQ5O5 ?? 'Always',
        ],
      ),
      _AssessmentQuestion(
        text: l10n?.assessmentQ6 ?? 'How well are you managing stress right now?',
        options: [
          l10n?.assessmentQ6O1 ?? 'Overwhelmed',
          l10n?.assessmentQ6O2 ?? 'Struggling',
          l10n?.assessmentQ6O3 ?? 'Coping',
          l10n?.assessmentQ6O4 ?? 'Managing well',
          l10n?.assessmentQ6O5 ?? 'Thriving',
        ],
      ),
    ];
  }
  
  List<_AssessmentQuestion> get _originalQuestions => _getLocalizedQuestions(context);

  // Shuffled options with their original score indices
  // Each question has a list of (displayText, originalScoreIndex) pairs
  late List<List<_ShuffledOption>> _shuffledOptions;
  
  // Maps questionIndex -> selected answer text
  final Map<int, String> _selectedAnswers = {};
  bool _isLoading = false;


  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _shuffleAllOptions();
  }

  void _shuffleAllOptions() {
    _shuffledOptions = _originalQuestions.map((question) {
      // Create list of options with their original indices
      final options = question.options.asMap().entries.map((entry) {
        return _ShuffledOption(text: entry.value, originalIndex: entry.key);
      }).toList();
      // Shuffle the options
      options.shuffle(_random);
      return options;
    }).toList();
  }

  Future<void> _handleAssessment() async {
    final l10n = AppLocalizations.of(context);
    if (_selectedAnswers.length < _originalQuestions.length) {
      showErrorSnackBar(context, l10n?.pleaseAnswerAllQuestions ?? 'Please answer all questions before getting your assessment.');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Submit assessment to backend API using actual answer text
      final result = await _apiClient.submitAssessment(
        feelingResponse: _selectedAnswers[0] ?? '',
        sleepQualityResponse: _selectedAnswers[1] ?? '',
        anxietyFrequencyResponse: _selectedAnswers[2] ?? '',
        energyLevelResponse: _selectedAnswers[3] ?? '',
        supportFeelingResponse: _selectedAnswers[4] ?? '',
        stressManagementResponse: _selectedAnswers[5] ?? '',
      );

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      // Show success message that assessment was saved to database
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white, size: 20),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Assessment saved successfully!',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.green.shade700,
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 6,
        ),
      );

      // Show results from backend response - Super attractive dialog
      await showDialog<void>(
        context: context,
        barrierColor: Colors.black.withOpacity(0.5),
        builder: (dialogContext) {
          return Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
            ),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 400),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF8B5FBF).withOpacity(0.2),
                    blurRadius: 30,
                    offset: const Offset(0, 10),
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header with gradient icon
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFF8B5FBF),
                                  Color(0xFF9B6FCF),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF8B5FBF).withOpacity(0.4),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.auto_awesome_rounded,
                              color: Colors.white,
                              size: 32,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              AppLocalizations.of(context)?.yourAiAssessment ?? 'Your AI Assessment',
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF1A1B41),
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),
                      // Score display - More attractive
                      Container(
                        padding: const EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              const Color(0xFF8B5FBF).withOpacity(0.15),
                              const Color(0xFF9B6FCF).withOpacity(0.08),
                              Colors.white,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: const Color(0xFF8B5FBF).withOpacity(0.3),
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF8B5FBF).withOpacity(0.1),
                              blurRadius: 15,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Builder(
                              builder: (context) {
                                final l10n = AppLocalizations.of(context);
                                return Text(
                                  l10n?.assessmentScore ?? 'Mood Score',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    color: Color(0xFF6B6B8E),
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.5,
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '${result.moodScore}',
                                  style: const TextStyle(
                                    fontSize: 56,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF8B5FBF),
                                    height: 1,
                                    letterSpacing: -2,
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 12, left: 4),
                                  child: Text(
                                    '/100',
                                    style: TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF8B5FBF).withOpacity(0.6),
                                      height: 1,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            // Score indicator bar
                            Container(
                              height: 8,
                              decoration: BoxDecoration(
                                color: Colors.grey.shade200,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: result.moodScore / 100,
                                child: Container(
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFF8B5FBF),
                                        Color(0xFF9B6FCF),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      // Feedback message - Enhanced
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFDFBFF),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: const Color(0xFFE8E8E8),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.sentiment_satisfied_alt,
                              color: Color(0xFF8B5FBF),
                              size: 24,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Text(
                                result.feedbackMessage,
                                style: const TextStyle(
                                  fontSize: 16,
                                  height: 1.6,
                                  color: Color(0xFF1A1B41),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      // Tip section - More attractive
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              const Color(0xFF8B5FBF).withOpacity(0.12),
                              const Color(0xFF9B6FCF).withOpacity(0.08),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: const Color(0xFF8B5FBF).withOpacity(0.3),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF8B5FBF).withOpacity(0.1),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFF8B5FBF).withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.lightbulb_rounded,
                                color: Color(0xFF8B5FBF),
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Builder(
                                    builder: (context) {
                                      final l10n = AppLocalizations.of(context);
                                      return Text(
                                        l10n?.tip ?? 'Tip',
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF8B5FBF),
                                          letterSpacing: 0.5,
                                        ),
                                      );
                                    },
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    result.feedbackTip,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      height: 1.5,
                                      color: Color(0xFF1A1B41),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),
                      // Action buttons - Enhanced
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: const Color(0xFFE0E0E0),
                                  width: 1.5,
                                ),
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: () {
                                    Navigator.of(dialogContext).pop();
                                    Navigator.of(context).pop();
                                  },
                                  borderRadius: BorderRadius.circular(16),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(vertical: 16),
                                    child: const Center(
                                      child: Text(
                                        'Back',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF6B6B8E),
                                          fontSize: 16,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            flex: 2,
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF8B5FBF),
                                    Color(0xFF9B6FCF),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF8B5FBF).withOpacity(0.4),
                                    blurRadius: 12,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: () {
                                    Navigator.of(dialogContext).pop();
                                    _retakeAssessment();
                                  },
                                  borderRadius: BorderRadius.circular(16),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(vertical: 16),
                                    child: const Center(
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.refresh_rounded,
                                            color: Colors.white,
                                            size: 20,
                                          ),
                                          SizedBox(width: 8),
                                          Text(
                                            'Retake',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              color: Colors.white,
                                              fontSize: 16,
                                              letterSpacing: 0.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );
    } on ApiClientException catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      // Show specific error message
      String errorMessage = e.message;
      if (errorMessage.contains('Unable to fetch assessments') || 
          errorMessage.contains('No assessments available')) {
        errorMessage = 'Assessment service is not available. Showing local results.';
      } else if (errorMessage.contains('Unable to map answers')) {
        errorMessage = 'Could not match your answers. Showing local results.';
      } else if (errorMessage.contains('401') || errorMessage.contains('log in')) {
        errorMessage = 'Please log in to save your assessment. Showing local results.';
      } else {
        errorMessage = 'Could not save to server: ${e.message}. Showing local results.';
      }

      // Fallback to local calculation if API fails
      // Calculate scores from answers locally
      final scores = _selectedAnswers.entries.map((entry) {
        final options = _originalQuestions[entry.key].options;
        final index = options.indexOf(entry.value);
        // Return 0 if answer not found (shouldn't happen, but safety check)
        return index >= 0 ? index : 0;
      }).toList();
      
      // Safety check: ensure we have scores to calculate
      if (scores.isEmpty) {
        if (!mounted) return;
        showErrorSnackBar(context, 'Unable to calculate assessment. Please try again.');
        return;
      }
      
      final double averageScore = scores.reduce((a, b) => a + b) / scores.length;
      // Scale from 0-_maxOptionIndex to 0-100, with safety check for division by zero
      final int moodScore = _maxOptionIndex > 0 
          ? (averageScore / _maxOptionIndex * 100).round().clamp(0, 100)
          : 0;
      final _AssessmentFeedback feedback = _generateFeedback(moodScore);

      // Show attractive, less intrusive error message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.info_outline_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  errorMessage,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.orange.shade700,
          duration: const Duration(seconds: 5),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 6,
        ),
      );

      await showDialog<void>(
        context: context,
        barrierColor: Colors.black.withOpacity(0.5),
        builder: (dialogContext) {
          return Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
            ),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 400),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF8B5FBF).withOpacity(0.2),
                    blurRadius: 30,
                    offset: const Offset(0, 10),
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header with gradient icon
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFF8B5FBF),
                                  Color(0xFF9B6FCF),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF8B5FBF).withOpacity(0.4),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.auto_awesome_rounded,
                              color: Colors.white,
                              size: 32,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              AppLocalizations.of(context)?.yourAiAssessment ?? 'Your AI Assessment',
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF1A1B41),
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),
                      // Score display - More attractive
                      Container(
                        padding: const EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              const Color(0xFF8B5FBF).withOpacity(0.15),
                              const Color(0xFF9B6FCF).withOpacity(0.08),
                              Colors.white,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: const Color(0xFF8B5FBF).withOpacity(0.3),
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF8B5FBF).withOpacity(0.1),
                              blurRadius: 15,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Builder(
                              builder: (context) {
                                final l10n = AppLocalizations.of(context);
                                return Text(
                                  l10n?.assessmentScore ?? 'Mood Score',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    color: Color(0xFF6B6B8E),
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.5,
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '$moodScore',
                                  style: const TextStyle(
                                    fontSize: 56,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF8B5FBF),
                                    height: 1,
                                    letterSpacing: -2,
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 12, left: 4),
                                  child: Text(
                                    '/100',
                                    style: TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF8B5FBF).withOpacity(0.6),
                                      height: 1,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            // Score indicator bar
                            Container(
                              height: 8,
                              decoration: BoxDecoration(
                                color: Colors.grey.shade200,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: moodScore / 100,
                                child: Container(
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFF8B5FBF),
                                        Color(0xFF9B6FCF),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      // Feedback message - Enhanced
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFDFBFF),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: const Color(0xFFE8E8E8),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.sentiment_satisfied_alt,
                              color: Color(0xFF8B5FBF),
                              size: 24,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Text(
                                feedback.message,
                                style: const TextStyle(
                                  fontSize: 16,
                                  height: 1.6,
                                  color: Color(0xFF1A1B41),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      // Tip section - More attractive
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              const Color(0xFF8B5FBF).withOpacity(0.12),
                              const Color(0xFF9B6FCF).withOpacity(0.08),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: const Color(0xFF8B5FBF).withOpacity(0.3),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF8B5FBF).withOpacity(0.1),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFF8B5FBF).withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.lightbulb_rounded,
                                color: Color(0xFF8B5FBF),
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Builder(
                                    builder: (context) {
                                      final l10n = AppLocalizations.of(context);
                                      return Text(
                                        l10n?.tip ?? 'Tip',
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF8B5FBF),
                                          letterSpacing: 0.5,
                                        ),
                                      );
                                    },
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    feedback.tip,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      height: 1.5,
                                      color: Color(0xFF1A1B41),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),
                      // Action buttons - Enhanced
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: const Color(0xFFE0E0E0),
                                  width: 1.5,
                                ),
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: () {
                                    Navigator.of(dialogContext).pop();
                                    Navigator.of(context).pop();
                                  },
                                  borderRadius: BorderRadius.circular(16),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(vertical: 16),
                                    child: const Center(
                                      child: Text(
                                        'Back',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF6B6B8E),
                                          fontSize: 16,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            flex: 2,
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF8B5FBF),
                                    Color(0xFF9B6FCF),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF8B5FBF).withOpacity(0.4),
                                    blurRadius: 12,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: () {
                                    Navigator.of(dialogContext).pop();
                                    _retakeAssessment();
                                  },
                                  borderRadius: BorderRadius.circular(16),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(vertical: 16),
                                    child: const Center(
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.refresh_rounded,
                                            color: Colors.white,
                                            size: 20,
                                          ),
                                          SizedBox(width: 8),
                                          Text(
                                            'Retake',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              color: Colors.white,
                                              fontSize: 16,
                                              letterSpacing: 0.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );
    }
  }

  void _retakeAssessment() {
    setState(() {
      _selectedAnswers.clear();
      _shuffleAllOptions(); // Shuffle options for retake
      _isLoading = false;
    });
  }

  _AssessmentFeedback _generateFeedback(int score) {
    if (score == 100) {
      return const _AssessmentFeedback(
        message:
            '🎉 Wow! You achieved a perfect score! You are in an amazing state of wellbeing!',
        tip:
            'Keep doing what you\'re doing - you\'re truly thriving! Consider sharing your positive energy with others.',
      );
    } else if (score >= 90) {
      return const _AssessmentFeedback(
        message:
            '🌟 Outstanding! You are in an excellent state of mental wellbeing!',
        tip:
            'Your positive habits are clearly working. Keep nurturing your wellbeing and inspire others around you.',
      );
    } else if (score >= 80) {
      return const _AssessmentFeedback(
        message:
            'You appear to be in a positive and stable mood. Keep nurturing your wellbeing.',
        tip:
            'Continue your habits that work well—perhaps share your positivity with someone today.',
      );
    } else if (score >= 60) {
      return const _AssessmentFeedback(
        message: 'You seem slightly stressed but generally balanced.',
        tip: 'Try a short mindfulness break or journaling to stay grounded.',
      );
    } else if (score >= 40) {
      return const _AssessmentFeedback(
        message: 'You may be experiencing some stress or low mood right now.',
        tip:
            'Consider reaching out to a friend and practicing deep breathing today.',
      );
    } else {
      return const _AssessmentFeedback(
        message: 'Your responses suggest notable stress or low mood.',
        tip:
            'It might help to speak with someone you trust or a mental health professional.',
      );
    }
  }

  int get _maxOptionIndex => _originalQuestions.first.options.length - 1;

  @override
  Widget build(BuildContext context) {
    final progress = _selectedAnswers.length / _originalQuestions.length;
    
    return Scaffold(
      backgroundColor: const Color(0xFFFDFBFF),
      appBar: AppBar(
        backgroundColor: const Color(0xFF8B5FBF),
        elevation: 0,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color(0xFF8B5FBF),
                const Color(0xFF9B6FCF),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.favorite,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              AppLocalizations.of(context)?.wellnessPulse ?? 'Wellness Pulse',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 20,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Progress indicator
                  if (_selectedAnswers.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            const Color(0xFF8B5FBF).withOpacity(0.1),
                            const Color(0xFF9B6FCF).withOpacity(0.05),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFF8B5FBF).withOpacity(0.2),
                        ),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Progress',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF1A1B41),
                                ),
                              ),
                              Text(
                                '${_selectedAnswers.length}/${_originalQuestions.length}',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF8B5FBF),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 8,
                              backgroundColor: Colors.grey.shade200,
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                Color(0xFF8B5FBF),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                  // Intro section with gradient background - More attractive
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF8B5FBF).withOpacity(0.15),
                          const Color(0xFF9B6FCF).withOpacity(0.08),
                          Colors.white,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: const Color(0xFF8B5FBF).withOpacity(0.3),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF8B5FBF).withOpacity(0.1),
                          blurRadius: 20,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                Color(0xFF8B5FBF),
                                Color(0xFF9B6FCF),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF8B5FBF).withOpacity(0.4),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.psychology,
                            color: Colors.white,
                            size: 32,
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'AI-Powered Assessment',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF8B5FBF),
                                  letterSpacing: 0.3,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                AppLocalizations.of(context)?.assessmentIntro ?? 
                                'Take a moment to reflect on how you\'re doing. Answer a few quick questions to receive AI-guided insights on your mood and stress levels.',
                                style: const TextStyle(
                                  fontSize: 14,
                                  height: 1.6,
                                  color: Color(0xFF1A1B41),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Questions
                  ..._originalQuestions.asMap().entries.map(
                        (entry) => Padding(
                          padding: const EdgeInsets.only(bottom: 20),
                          child: _ShuffledQuestionCard(
                            questionText: entry.value.text,
                            shuffledOptions: _shuffledOptions[entry.key],
                            selectedAnswerText: _selectedAnswers[entry.key],
                            onOptionSelected: (answerText) {
                              setState(() {
                                _selectedAnswers[entry.key] = answerText;
                              });
                            },
                          ),
                        ),
                      ),
                  const SizedBox(height: 28),
                  // Get Assessment Button - Super attractive design
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF8B5FBF),
                          Color(0xFF9B6FCF),
                          Color(0xFFAB7FDF),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF8B5FBF).withOpacity(0.4),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                          spreadRadius: 0,
                        ),
                        BoxShadow(
                          color: const Color(0xFF8B5FBF).withOpacity(0.2),
                          blurRadius: 40,
                          offset: const Offset(0, 4),
                          spreadRadius: -10,
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: _isLoading ? null : _handleAssessment,
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.auto_awesome,
                                  color: Colors.white,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Text(
                                AppLocalizations.of(context)?.getMyAssessment ?? 'Get My Assessment',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                  color: Colors.white,
                                  shadows: [
                                    Shadow(
                                      color: Colors.black26,
                                      offset: Offset(0, 2),
                                      blurRadius: 4,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Retake Assessment Button - More attractive
                  Center(
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFF8B5FBF).withOpacity(0.3),
                          width: 1.5,
                        ),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: _isLoading ? null : _retakeAssessment,
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 28,
                              vertical: 14,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF8B5FBF).withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    Icons.refresh_rounded,
                                    size: 18,
                                    color: Color(0xFF8B5FBF),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  AppLocalizations.of(context)?.retakeAssessment ?? 'Retake Assessment',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF8B5FBF),
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
            if (_isLoading)
              Container(
                color: Colors.black.withOpacity(0.3),
                child: const Center(child: _LoadingCard()),
              ),
          ],
        ),
      ),
    );
  }
}

/// Represents a shuffled option with its display text and original score index
class _ShuffledOption {
  const _ShuffledOption({required this.text, required this.originalIndex});

  final String text;
  final int originalIndex; // The score value (0-4)
}

class _ShuffledQuestionCard extends StatelessWidget {
  const _ShuffledQuestionCard({
    required this.questionText,
    required this.shuffledOptions,
    required this.selectedAnswerText,
    required this.onOptionSelected,
  });

  final String questionText;
  final List<_ShuffledOption> shuffledOptions;
  final String? selectedAnswerText; // The answer text that was selected
  final ValueChanged<String> onOptionSelected; // Called with answer text

  @override
  Widget build(BuildContext context) {
    final isSelected = selectedAnswerText != null;
    
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          if (isSelected)
            BoxShadow(
              color: const Color(0xFF8B5FBF).withOpacity(0.25),
              blurRadius: 20,
              offset: const Offset(0, 8),
              spreadRadius: 0,
            )
          else
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
        ],
        border: Border.all(
          color: isSelected 
              ? const Color(0xFF8B5FBF).withOpacity(0.4)
              : Colors.transparent,
          width: isSelected ? 2.5 : 0,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFF8B5FBF).withOpacity(0.2),
                        const Color(0xFF9B6FCF).withOpacity(0.15),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFF8B5FBF).withOpacity(0.3),
                    ),
                  ),
                  child: const Icon(
                    Icons.help_outline_rounded,
                    color: Color(0xFF8B5FBF),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    questionText,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1A1B41),
                      height: 1.4,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            ...shuffledOptions.map(
                  (option) {
                    final isOptionSelected = selectedAnswerText == option.text;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        gradient: isOptionSelected
                            ? LinearGradient(
                                colors: [
                                  const Color(0xFF8B5FBF).withOpacity(0.15),
                                  const Color(0xFF9B6FCF).withOpacity(0.1),
                                ],
                              )
                            : null,
                        color: isOptionSelected
                            ? null
                            : const Color(0xFFFAFAFA),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isOptionSelected
                              ? const Color(0xFF8B5FBF).withOpacity(0.4)
                              : const Color(0xFFE8E8E8),
                          width: isOptionSelected ? 2 : 1.5,
                        ),
                        boxShadow: isOptionSelected
                            ? [
                                BoxShadow(
                                  color: const Color(0xFF8B5FBF).withOpacity(0.15),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ]
                            : null,
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => onOptionSelected(option.text),
                          borderRadius: BorderRadius.circular(16),
                          child: RadioListTile<String>(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            activeColor: const Color(0xFF8B5FBF),
                            title: Text(
                              option.text,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: isOptionSelected
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                color: isOptionSelected
                                    ? const Color(0xFF8B5FBF)
                                    : const Color(0xFF1A1B41),
                                letterSpacing: 0.2,
                              ),
                            ),
                            value: option.text,
                            groupValue: selectedAnswerText,
                            onChanged: (value) {
                              if (value != null) {
                                onOptionSelected(value);
                              }
                            },
                          ),
                        ),
                      ),
                    );
                  },
                ),
          ],
        ),
      ),
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      elevation: 12,
      shadowColor: const Color(0xFF8B5FBF).withOpacity(0.3),
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(
              color: Color(0xFF8B5FBF),
              strokeWidth: 3,
            ),
            const SizedBox(height: 20),
            Builder(
              builder: (context) => Text(
                AppLocalizations.of(context)?.analyzingResponses ?? 
                'Analyzing your responses...',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1A1B41),
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'This may take a moment',
              style: TextStyle(
                fontSize: 13,
                color: Color(0xFF6B6B8E),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AssessmentQuestion {
  const _AssessmentQuestion({required this.text, required this.options});

  final String text;
  final List<String> options;
}

class _AssessmentFeedback {
  const _AssessmentFeedback({required this.message, required this.tip});

  final String message;
  final String tip;
}