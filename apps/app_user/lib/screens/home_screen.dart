import 'dart:async';
import 'dart:convert';

import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb, mapEquals, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
// Removed flutter_native_timezone plugin - using built-in Dart timezone support instead

import 'package:common/api/api_client.dart';
import 'package:common/widgets/widgets.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:uuid/uuid.dart';
import '../main.dart';
import '../widgets/rating_dialog.dart';
import 'advanced_care_support_page.dart';
import 'affirmations_page.dart';
import 'assessment_page.dart';
import 'breathing_page.dart';
import 'expert_connect_page.dart';
import 'guidelines_page.dart';
import 'insights_reports_page.dart';
import 'journal_page.dart';
import 'login_screen.dart';
import 'meditation_page.dart';
import 'mindcare_booster_page.dart';
import 'music_page.dart';
import 'history_center_page.dart';
import 'support_groups_page.dart';
import 'upcoming_sessions_page.dart';
import 'wallet_page.dart';
import 'wellness_journal_page.dart';
import 'wellness_plan_page.dart';
import 'professional_guidance_page.dart';
import 'schedule_session_page.dart';
import 'settings_page.dart';
import 'audio_call_screen.dart';
import '../l10n/app_localizations.dart';
import '../widgets/localized_widget_mixin.dart';

class HomeScreen extends StatefulWidget {
  final Map<String, dynamic>? profile;

  const HomeScreen({super.key, required this.profile});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with LocalizedWidgetMixin {
  final ApiClient _api = ApiClient();
  late Map<String, dynamic> _profile;

  @override
  void initState() {
    super.initState();
    final data = widget.profile ?? {};
    _profile = {
      'username': data['username'] ?? '',
      'email': data['email'] ?? '',
      'full_name': data['full_name'] ?? '',
      'nickname': data['nickname'] ?? '',
      'phone': data['phone'] ?? '',
      'age': data['age'],
      'gender': data['gender'] ?? '',
      'profile_photo': data['profile_photo'],
      'preferences': data['preferences'] ?? '',
      'last_mood': data['last_mood'] ?? 3,
      'mood_updates_count': data['mood_updates_count'] ?? 0,
      'mood_updates_date': data['mood_updates_date'],
    };
  }

  Future<void> _logout() async {
    await _api.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  void _updateProfile(Map<String, dynamic> updated) {
    setState(() {
      _profile = {
        ..._profile,
        ...updated,
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    return DashboardPage(
      profile: _profile,
      onProfileUpdated: _updateProfile,
      onLogout: _logout,
    );
  }
}

/* ---------- Palette ---------- */
class _Palette {
  static const primary = Color(0xFF8B5FBF);
  static const accent = Color(0xFF4AC6B7);
  static const bg = Color(0xFFFDFBFF);
  static const cardBg = Color(0xFFFFFFFF);
  static const text = Color(0xFF1A1B41);
  static const subtext = Color(0xFF6B6B8E);
  static const soft = Color(0xFFF0EBFF);
  static const border = Color(0xFFF5F3FF);
}

class DashboardPage extends StatefulWidget {
  final Map<String, dynamic> profile;
  final ValueChanged<Map<String, dynamic>> onProfileUpdated;
  final Future<void> Function() onLogout;

  const DashboardPage({
    super.key,
    required this.profile,
    required this.onProfileUpdated,
    required this.onLogout,
  });

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> with LocalizedWidgetMixin {
  final ApiClient _api = ApiClient();
  static const _maxMoodUpdatesPerDay = 3;

  double _currentMoodValue = 3;
  double _lastCommittedMood = 3;
  int _moodUpdatesToday = 0;
  bool _moodUpdating = false;
  String? _timeZoneName;

  int _walletAmount = 0;
  bool _walletLoading = false;
  Map<String, int> _walletMinimums = const {"call": 100, "chat": 50};

  late Map<String, dynamic> profile;

  String _formatNameForDisplay(String name) {
    if (name.trim().isEmpty) return AppLocalizations.of(context)?.soulSupportUser ?? 'Soul Support User';
    return name
        .split(RegExp(r'\s+'))
        .map((part) => part.isEmpty
            ? ''
            : '${part[0].toUpperCase()}${part.substring(1).toLowerCase()}')
        .where((part) => part.isNotEmpty)
        .join(' ');
  }

  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    profile = Map<String, dynamic>.from(widget.profile);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadWalletBalance();
    });
    _initMoodState();
    // Auto-refresh wallet and data every 5 seconds for real-time updates
    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (mounted) {
        _loadWalletBalance();
      }
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant DashboardPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!mapEquals(oldWidget.profile, widget.profile)) {
      setState(() {
        profile = Map<String, dynamic>.from(widget.profile);
      });
    }
  }

  Future<void> _loadWalletBalance() async {
    if (_walletLoading) return;
    setState(() {
      _walletLoading = true;
    });
    try {
      final wallet = await _api.getWallet();
      if (!mounted) return;
      final oldAmount = _walletAmount;
      setState(() {
        _walletAmount = wallet.amount;
        _walletMinimums = wallet.minimumBalance;
      });
      // Log balance change for debugging
      if (oldAmount != _walletAmount) {
        appLogger
            .info('Wallet balance updated: ₹$oldAmount -> ₹$_walletAmount');
      }
    } on ApiClientException catch (error) {
      appLogger.error('Wallet load failed: ${error.message}');
      if (mounted) {
        setState(() {
          _walletAmount = 0;
        });
      }
    } catch (error) {
      appLogger.error('Failed to load wallet', error);
    } finally {
      if (mounted) {
        setState(() {
          _walletLoading = false;
        });
      }
    }
  }

  Future<void> _initMoodState() async {
    // Use built-in Dart timezone support instead of plugin
    String? detectedTz;
    try {
      // Get timezone offset and convert to IANA-like format
      // Format: UTC+5:30 or UTC-8:00
      final now = DateTime.now();
      final local = now.toLocal();
      final utc = now.toUtc();
      final offset = local.difference(utc);
      final totalMinutes = offset.inMinutes;
      final hours = totalMinutes ~/ 60;
      final minutes = totalMinutes.abs() % 60;
      final sign = totalMinutes >= 0 ? '+' : '-';
      detectedTz =
          'UTC$sign${hours.abs().toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}';
    } catch (error) {
      appLogger.debug('Unable to read device timezone', error);
      // Fallback to UTC if detection fails
      detectedTz = 'UTC+00:00';
    }

    final lastMood = profile['last_mood'];
    final updatesUsed = profile['mood_updates_count'];

    if (!mounted) return;
    setState(() {
      _timeZoneName = detectedTz;
      if (lastMood is num) {
        _currentMoodValue = lastMood.toDouble().clamp(1, 5);
        _lastCommittedMood = _currentMoodValue;
      }
      if (updatesUsed is int) {
        _moodUpdatesToday = updatesUsed;
      }
    });
  }

  Future<void> _attemptMoodChange(double newValue,
      {String? feedbackEmoji}) async {
    final normalized = newValue.clamp(1, 5).toDouble();
    if (_moodUpdating || _lastCommittedMood.round() == normalized.round()) {
      if (mounted) {
        setState(() => _currentMoodValue = _lastCommittedMood);
      }
      return;
    }

    setState(() {
      _currentMoodValue = normalized;
      _moodUpdating = true;
    });

    try {
      final result = await _api.updateMood(
        value: normalized.round().toDouble(),
        timezone: _timeZoneName,
      );
      if (!mounted) return;

      if (result.status == MoodUpdateStatus.limitReached) {
        setState(() {
          _currentMoodValue = _lastCommittedMood;
          if (result.timezone != null && result.timezone!.trim().isNotEmpty) {
            profile['timezone'] = result.timezone!.trim();
          }
        });
        await _showMoodLimitDialog();
        return;
      }

      setState(() {
        _lastCommittedMood = normalized;
        _currentMoodValue = normalized;
        if (result.updatesUsed != null) {
          _moodUpdatesToday =
              result.updatesUsed!.clamp(0, _maxMoodUpdatesPerDay);
        }
        profile['last_mood'] = normalized.round();
        profile['mood_updates_count'] = _moodUpdatesToday;
        profile['mood_updates_date'] = DateTime.now().toIso8601String();
      });

      if (feedbackEmoji != null) {
        showSuccessSnackBar(context, '${AppLocalizations.of(context)?.moodUpdated ?? 'Mood updated'}: $feedbackEmoji');
      }
    } on ApiClientException catch (error) {
      if (!mounted) return;
      setState(() => _currentMoodValue = _lastCommittedMood);
      showErrorSnackBar(context, error.message);
    } catch (error) {
      if (!mounted) return;
      setState(() => _currentMoodValue = _lastCommittedMood);
      showErrorSnackBar(
          context, AppLocalizations.of(context)?.unableToUpdateMood ?? 'Unable to update mood. Please try again later.');
      appLogger.error('Mood update failed', error);
    } finally {
      if (mounted) {
        setState(() => _moodUpdating = false);
      }
    }
  }

  Future<void> _showMoodLimitDialog() async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.of(context)?.dailyLimitReached ?? 'Daily limit reached'),
        content: Text(
          AppLocalizations.of(context)?.moodUpdateLimit ?? 'You can update your mood only 3 times per day. Your limit is complete for today. Please try again after 12:00 AM.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppLocalizations.of(context)?.ok ?? 'OK'),
          ),
        ],
      ),
    );
  }

  void _handleMoodTap(double value, String emoji) {
    _attemptMoodChange(value, feedbackEmoji: emoji);
  }

  int get _remainingMoodUpdates => (_maxMoodUpdatesPerDay - _moodUpdatesToday)
      .clamp(0, _maxMoodUpdatesPerDay);

  int calculateProfileCompletion() {
    final preferredName =
        (profile['nickname'] as String?)?.trim().isNotEmpty == true
            ? profile['nickname']
            : profile['full_name'];
    final fields = [
      preferredName,
      profile['email'],
      profile['phone'],
      profile['age'],
      profile['gender'],
    ];
    final filled = fields.where((value) {
      if (value == null) return false;
      if (value is String && value.trim().isEmpty) return false;
      return true;
    }).length;
    return ((filled / fields.length) * 100).round();
  }

  Future<void> _openProfile() async {
    final updated = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => ProfilePage(
          initialProfile: profile,
        ),
      ),
    );
    if (updated != null) {
      // ProfilePage already updated the profile via updateProfile API
      // Just update local state with the returned data
      widget.onProfileUpdated({
        'full_name': updated['full_name'],
        'nickname': updated['nickname'],
        'phone': updated['phone'],
        'age': updated['age'],
        'gender': updated['gender'],
        'email': updated['email'],
        'profile_photo': updated['profile_photo'],
      });
      if (mounted) {
        showSuccessSnackBar(context, AppLocalizations.of(context)?.profileUpdated ?? 'Profile updated');
      }
    } else {
      setState(() {}); // trigger UI refresh to reflect any controller edits
    }
  }

  void _openFeature(String name) {
    final normalized = name.toLowerCase();
    if (normalized.contains('wellness plan') ||
        normalized.contains('view plan')) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const MyWellnessPlanPage()),
      );
      return;
    }
    if (normalized.contains('wellness journal')) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const WellnessJournalPage()),
      );
      return;
    }
    if (normalized.contains('journal')) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const MyJournalPage()),
      );
      return;
    }
    if (normalized.contains('guideline')) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const GuidelinesPage()),
      );
      return;
    }
    if (normalized.contains('mental health') ||
        normalized.contains('assessment')) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const AIAssessmentPage()),
      );
      return;
    }
    if (normalized.contains('expert connect')) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ExpertConnectPage()),
      );
      return;
    }
    if (normalized.contains('mindcare') || normalized.contains('booster')) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const MindCareBoosterPage()),
      );
      return;
    }
    if (normalized.contains('meditation')) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const MeditationPage()),
      );
      return;
    }
    if (normalized.contains('music')) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const MusicPage()),
      );
      return;
    }
    if (normalized.contains('breathing')) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const BreathingPage()),
      );
      return;
    }
    if (normalized.contains('affirmation')) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const AffirmationsPage()),
      );
      return;
    }
    if (normalized.contains('support group')) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const SupportGroupsPage()),
      );
      return;
    }
    if (normalized.contains('schedule session')) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ScheduleSessionPage()),
      );
      return;
    }
    if (normalized == 'schedule') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const UpcomingSessionsPage()),
      );
      return;
    }
    if (normalized.contains('insights') && normalized.contains('reports')) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const InsightsReportsPage()),
      );
      return;
    }
    if (normalized.contains('professional guidance')) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ProfessionalGuidancePage()),
      );
      return;
    }
    if (normalized.contains('settings')) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const SettingsPage()),
      );
      return;
    }
    if (normalized.contains('wallet')) {
      _openWallet();
      return;
    }
    if (normalized.contains('advanced care')) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const AdvancedCareSupportPage()),
      );
      return;
    }
    if (normalized.contains('recharge room')) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const MindCareBoosterPage()),
      );
      return;
    }
    _showFeatureDetails(name);
  }

  void _showFeatureDetails(String name) {
    final Map<String, String> featureContents = {
      'My Wellness Plan': 'Personalized daily mental-wellness roadmap.\n\n'
          'Section 1: "Daily Tasks"\n'
          '• Meditation (10 min)\n'
          '• Drink 2 L Water\n'
          '• Gratitude Note\n\n'
          'Section 2: "Weekly Goals"\n'
          '• No social media after 10 PM\n'
          '• 3 Workout Days\n\n'
          'Progress bar shows completion percentage. "Add Custom Task" button available.',
      'My Journal': 'Safe personal space for emotional reflection.\n\n'
          '• Add new entry (title, text, tags)\n'
          '• List of past entries with dates\n'
          '• Search or filter by tags\n\n'
          'Your private space to record thoughts and feelings.',
      'Schedule':
          'Manage upcoming counselling sessions or self-care reminders.\n\n'
              '• Calendar view\n'
              '• List of upcoming appointments + reminders\n'
              '• "Add New Event" button\n'
              '• Option: "Notify me 30 mins before session"\n\n'
              'Never miss an important wellness moment.',
      'Professional Guidance':
          'Resource hub for expert mental-health content.\n\n'
              'Explore:\n'
              '• Articles\n'
              '• Podcasts\n'
              '• Videos\n\n'
              'Each with title, short description, and read/listen/watch button.',
      'Schedule session': 'Book a counselling session for your convenient time.\n\n'
          'Select:\n'
          '• Date\n'
          '• Time slot\n'
          '• Session duration (30 / 45 / 60 mins)\n'
          '• Optional: choose counsellor or "auto assign"\n\n'
          'Confirms booking via email/notification. Syncs with counsellor\'s calendar.',
      'Mental Health':
          'AI-Based Assessment to help self-evaluate mental well-being.\n\n'
              'Answer 10–15 emotional health questions like:\n'
              '• "I\'ve been feeling anxious or restless lately."\n'
              '• "I have trouble concentrating."\n\n'
              'AI calculates score → categorizes results (Normal / Mild / Moderate / Severe).\n'
              'Generates recommendation or next step.',
      'Expert Connect':
          'Find and connect with counsellors based on your preferences.\n\n'
              'Filter by:\n'
              '• Male / Female counsellor\n'
              '• Expertise (Stress, Relationship, Career, Depression, etc.)\n'
              '• Rating or Language preference\n\n'
              'View counsellor profile & schedule session. AI suggests best counsellor match using your assessment.',
      'Meditation':
          'Guided relaxation using AI-generated meditation and ambient music.\n\n'
              'Categories:\n'
              '• Relaxation\n'
              '• Sleep\n'
              '• Focus\n'
              '• Gratitude\n'
              '• Breathing\n\n'
              'AI-generated voice and Mubert music provide guided experience.',
      'Journal': 'Space for logging emotions and experiences.\n\n'
          '• Add entry → Title, Note, Mood emoji\n'
          '• View past entries\n'
          '• Option to mark as 3-day journal or weekly summary\n\n'
          'AI suggests writing prompts and provides tone feedback.',
      'Support Groups': 'Engage with a safe and anonymous community.\n\n'
          'Choose groups:\n'
          '• Anxiety\n'
          '• Career Stress\n'
          '• Relationships\n'
          '• General Wellness\n\n'
          'Post thoughts anonymously. Comment and support other members.',
      'View Plan': 'Quick view of your wellness journey.\n\n'
          '• Today\'s tasks and goals\n'
          '• Progress indicators\n'
          '• Next scheduled activities\n'
          '• Quick actions to start/complete tasks',
      'Insights & Reports': 'Weekly mood trend snapshot + activity summary.\n\n'
          '• Your overall wellness looks balanced this week\n'
          '• Activity completion stats\n'
          '• Mood trend line\n'
          '• Recommended next steps based on your data',
      'MindCare Booster': 'Quick 1–2 minute instant wellness activities.\n\n'
          'Choose from:\n'
          '• Deep breathing cue (animation + audio)\n'
          '• Short music burst (AI-generated calm sound)\n'
          '• Positive affirmation (text/voice)\n\n'
          '"Breathe in peace... exhale stress... you\'re doing great."',
      'Advanced Care Support':
          'Counsellor-guided pathway to specialized care.\n\n'
              'Appears when counsellor recommends doctor consultation:\n'
              '• View recommended specialist\n'
              '• See available appointment slots\n'
              '• Book consultation directly\n\n'
              'Private, professional, and supportive transition to deeper care.',
      'Recharge Room': 'Your personal self-care space for relaxation.\n\n'
          'Choose your recharge mode:\n'
          '• Breathing: AI-guided deep breathing with animation\n'
          '• Music: Calming ambient or instrumental tracks\n'
          '• Affirmations: Spoken or written positive messages\n\n'
          'AI suggests duration based on your mood data.',
      'Guidelines': 'Community and usage guidelines will appear here.',
    };

    final content = featureContents[name] ??
        'This is a placeholder for "$name". Integrate the actual feature here.';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.4,
        minChildSize: 0.2,
        maxChildSize: 0.9,
        builder: (context, controller) {
          final theme = Theme.of(context);
          final colorScheme = theme.colorScheme;
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: SingleChildScrollView(
                    controller: controller,
                    child: Text(
                      content,
                      style: TextStyle(
                        fontSize: 14,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.bottomRight,
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      'Close',
                      style: TextStyle(color: colorScheme.primary),
                    ),
                  ),
                )
              ],
            ),
          );
        },
      ),
    );
  }

  void _openWallet() async {
    // Always refresh wallet before opening wallet page to ensure latest balance
    await _loadWalletBalance();

    await Navigator.push<int>(
      context,
      MaterialPageRoute(builder: (_) => const WalletPage()),
    );
    if (!mounted) return;
    // Always refresh wallet after returning from wallet page
    await _loadWalletBalance();
  }

  void _openChatbot() async {
    final minChatBalance = _walletMinimums['chat'] ?? 0;
    if (_walletAmount < minChatBalance) {
      showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Low Balance'),
          content: Text(
              "You need at least ₹$minChatBalance to start a chat. Please recharge to continue."),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel')),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _openWallet();
              },
              child: const Text('Recharge'),
            ),
          ],
        ),
      );
      return;
    }

    // Navigate to chat screen
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const ChatWithCounsellorPage()),
    );

    // Always refresh wallet balance when returning from chat
    // Add a small delay to ensure backend billing has completed
    // This ensures the balance is up-to-date after chat session ends
    if (mounted) {
      await Future.delayed(const Duration(milliseconds: 500));
      await _loadWalletBalance();
      // Wallet balance is refreshed silently without showing a popup
    }
  }

  void _navigateToDashboard() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => HomeScreen(profile: profile),
      ),
      (route) => false,
    );
  }

  String get _displayName {
    final nickname = profile['nickname'] as String? ?? '';
    if (nickname.trim().isNotEmpty) return nickname.trim();
    final fullName = profile['full_name'] as String? ?? '';
    if (fullName.isNotEmpty) return fullName;
    final username = profile['username'] as String? ?? '';
    return username.isNotEmpty ? username : 'Soul Support User';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final profileCompletion = calculateProfileCompletion();
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: AppBar(
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu_rounded),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        titleSpacing: 0,
        title: Text(
          'Soul Support',
          style: TextStyle(color: theme.appBarTheme.foregroundColor),
        ),
        backgroundColor: theme.appBarTheme.backgroundColor,
        centerTitle: false,
        actions: [
          IconButton(
            icon: Icon(
              Icons.account_balance_wallet_outlined,
              color: theme.appBarTheme.foregroundColor,
            ),
            onPressed: _openWallet,
          ),
          IconButton(
            icon: CircleAvatar(
              backgroundColor: colorScheme.secondary,
              backgroundImage: profile['profile_photo'] != null && profile['profile_photo'].toString().isNotEmpty
                  ? NetworkImage(profile['profile_photo'] as String) as ImageProvider?
                  : null,
              child: profile['profile_photo'] == null || profile['profile_photo'].toString().isEmpty
                  ? Text(
                      _displayName.isNotEmpty ? _displayName[0].toUpperCase() : 'U',
                      style: TextStyle(color: colorScheme.onSecondary),
                    )
                  : null,
            ),
            onPressed: _openProfile,
          ),
          const SizedBox(width: 8),
        ],
      ),
      drawer: _buildDrawer(profileCompletion),
      body: Stack(
        children: [
          Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: screenWidth > 600 ? screenWidth * 0.1 : 16,
                    vertical: 14,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeader(profileCompletion),
                      const SizedBox(height: 20),
                      _buildMoodCard(),
                      const SizedBox(height: 14),
                      _buildUpcomingCard(),
                      const SizedBox(height: 16),
                      Builder(
                        builder: (context) {
                          final theme = Theme.of(context);
                          final colorScheme = theme.colorScheme;
                          return Text(
                            AppLocalizations.of(context)?.quickAccess ?? 'QUICK ACCESS',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                            ),
                          );
                        },
                      ),
                      Builder(
                        builder: (context) {
                          final theme = Theme.of(context);
                          final colorScheme = theme.colorScheme;
                          return Text(
                            AppLocalizations.of(context)?.essentialWellnessServices ?? 'Essential Wellness Services',
                            style: TextStyle(
                              fontSize: 16,
                              color: colorScheme.onSurface.withOpacity(0.7),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 20),
                      _buildQuickAccessGrid(screenWidth),
                      const SizedBox(height: 8),
                      WellnessExtras(onOpenFeature: _openFeature),
                      const SizedBox(height: 12),
                      // reduced bottom spacing so Recharge Room sits closer to footer
                      const SizedBox(height: 0),
                    ],
                  ),
                ),
              ),
              _buildFooter(),
            ],
          ),
          Positioned(
            bottom: 80,
            right: 18,
            child: FloatingChatWidget(onTap: _openChatbot),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(int completion) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final greeting = _displayName.split(' ').first;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colorScheme.primary,
            colorScheme.secondary,
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary.withOpacity(0.25),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${l10n?.welcome ?? 'Welcome'}, $greeting',
            style: TextStyle(
              color: colorScheme.onPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n?.wellnessMomentum ?? 'Let\'s keep your wellness momentum strong today.',
            style: TextStyle(color: colorScheme.onPrimary.withOpacity(0.9)),
          ),
          const SizedBox(height: 16),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildMoodCard() {
    const gradients = [
      [Color(0xFFFEE3E2), Color(0xFFFFB7B6)],
      [Color(0xFFE8EAF2), Color(0xFFCED3E5)],
      [Color(0xFFF5F3FF), Color(0xFFE9E5FF)],
      [Color(0xFFE2F5EA), Color(0xFFBFE5CE)],
      [Color(0xFFFFECB8), Color(0xFFFFE08C)],
    ];
    const emojis = [
      '😭',
      '😞',
      '😐',
      '🙂',
      '😍'
    ]; // Very Bad, Bad, Neutral, Good, Excellent

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    return Card(
      color: theme.cardColor,
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppLocalizations.of(context)?.dailyMoodCheckin ?? 'Daily Mood Check-in',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 18,
                color: _Palette.text,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              AppLocalizations.of(context)?.tapHowYouFeel ?? 'Tap how you feel today and slide to fine tune.',
              style: const TextStyle(color: _Palette.subtext, fontSize: 13),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(emojis.length, (index) {
                final idx = index + 1;
                final isSelected = _currentMoodValue.round() == idx;
                final colors = gradients[index];
                final l10n = AppLocalizations.of(context);
                final labels = [
                  l10n?.veryBad ?? 'Very Bad',
                  l10n?.bad ?? 'Bad',
                  l10n?.neutral ?? 'Neutral',
                  l10n?.good ?? 'Good',
                  l10n?.excellent ?? 'Excellent'
                ];
                return GestureDetector(
                  onTap: _moodUpdating
                      ? null
                      : () => _handleMoodTap(idx.toDouble(), emojis[index]),
                  child: Column(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: colors,
                          ),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: colors.first.withOpacity(0.25),
                              blurRadius: 12,
                              offset: const Offset(0, 6),
                            ),
                          ],
                          border: Border.all(
                            color: isSelected
                                ? _Palette.primary
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: Text(
                          emojis[index],
                          style: const TextStyle(fontSize: 26),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        labels[index],
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.normal,
                          color:
                              isSelected ? _Palette.primary : _Palette.subtext,
                        ),
                      ),
                      const SizedBox(height: 4),
                      AnimatedOpacity(
                        opacity: isSelected ? 1 : 0,
                        duration: const Duration(milliseconds: 200),
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: _Palette.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
            const SizedBox(height: 18),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: colorScheme.primary,
                inactiveTrackColor: colorScheme.primary.withOpacity(0.2),
                trackHeight: 6,
                thumbColor: colorScheme.primary,
                overlayColor: colorScheme.primary.withOpacity(0.2),
                tickMarkShape:
                    const RoundSliderTickMarkShape(tickMarkRadius: 2),
                activeTickMarkColor: colorScheme.onSurface,
                inactiveTickMarkColor: colorScheme.onSurface.withOpacity(0.5),
              ),
              child: Slider(
                value: _currentMoodValue,
                min: 1,
                max: 5,
                divisions: 4,
                label: _currentMoodValue.toStringAsFixed(1),
                onChanged: _moodUpdating
                    ? null
                    : (value) => setState(() => _currentMoodValue = value),
                onChangeEnd:
                    _moodUpdating ? null : (value) => _attemptMoodChange(value),
              ),
            ),
            const SizedBox(height: 4),
            Builder(
              builder: (context) {
                final l10n = AppLocalizations.of(context);
                final theme = Theme.of(context);
                final colorScheme = theme.colorScheme;
                return Text(
                  '${l10n?.moodScore ?? 'Mood score'}: ${_currentMoodValue.toStringAsFixed(1)} / 5',
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.onSurface.withOpacity(0.7),
                  ),
                );
              },
            ),
            const SizedBox(height: 6),
            Builder(
              builder: (context) {
                final l10n = AppLocalizations.of(context);
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Builder(
                      builder: (context) {
                        final theme = Theme.of(context);
                        final colorScheme = theme.colorScheme;
                        return Text(
                          '${l10n?.mood ?? 'Mood'}: ${_moodEmoji(_currentMoodValue)}',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: colorScheme.onSurface,
                          ),
                        );
                      },
                    ),
                    Builder(
                      builder: (context) {
                        final theme = Theme.of(context);
                        final colorScheme = theme.colorScheme;
                        return Container(
                          padding:
                              const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: theme.brightness == Brightness.dark
                                ? colorScheme.primary.withOpacity(0.2)
                                : _Palette.soft,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${l10n?.updatesLeft ?? 'Updates left'}: $_remainingMoodUpdates / $_maxMoodUpdatesPerDay',
                            style: TextStyle(
                              fontSize: 12,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 4),
            Builder(
              builder: (context) {
                final l10n = AppLocalizations.of(context);
                return Text(
                  "${l10n?.todaysNote ?? 'Today\'s note'}: ${_currentMoodValue.round() >= 4 ? (l10n?.feelingOkay ?? 'Feeling okay') : (l10n?.needSupport ?? 'Need support')}",
                  style: const TextStyle(color: _Palette.subtext, fontSize: 13),
                );
              },
            ),
            const SizedBox(height: 6),
            Builder(
              builder: (context) {
                final l10n = AppLocalizations.of(context);
                return Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Icon(Icons.access_time,
                        size: 16, color: _Palette.subtext),
                    Text(
                      '${l10n?.resetsAt ?? 'Resets at'} 12:00 AM (${_moodResetTimezoneLabel(context)})',
                      style: const TextStyle(fontSize: 12, color: _Palette.subtext),
                      softWrap: true,
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  String _moodEmoji(double value) {
    switch (value.round()) {
      case 1:
        return '😭'; // Very Bad
      case 2:
        return '😞'; // Bad
      case 3:
        return '😐'; // Neutral
      case 4:
        return '🙂'; // Good
      case 5:
        return '😍'; // Excellent
      default:
        return '🙂';
    }
  }

  String _moodResetTimezoneLabel(BuildContext context) {
    final stored = profile['timezone'];
    String? tz;
    if (stored is String && stored.trim().isNotEmpty) {
      tz = stored.trim();
    } else if (_timeZoneName != null && _timeZoneName!.trim().isNotEmpty) {
      tz = _timeZoneName!.trim();
    }
    if (tz == null || tz.isEmpty) return AppLocalizations.of(context)?.localTime ?? 'local time';
    return tz.replaceAll('_', ' ');
  }

  Widget _buildUpcomingCard() {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: theme.brightness == Brightness.dark
              ? [
                  colorScheme.primary.withOpacity(0.3),
                  colorScheme.secondary.withOpacity(0.3),
                ]
              : const [Color(0xFFDCD6FF), Color(0xFFB8C5FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: (theme.brightness == Brightness.dark
                    ? colorScheme.primary
                    : const Color(0xFFDCD6FF))
                .withOpacity(0.5),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: theme.brightness == Brightness.dark
                  ? colorScheme.surface
                  : Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(Icons.calendar_today, color: colorScheme.primary),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppLocalizations.of(context)?.upcoming ?? 'Upcoming',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  AppLocalizations.of(context)?.checkPlannedSessions ?? 'Check your planned sessions and daily self-care reminders.',
                  style: TextStyle(
                    color: colorScheme.onSurface.withOpacity(0.7),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          Builder(
            builder: (context) {
              final theme = Theme.of(context);
              final colorScheme = theme.colorScheme;
              return ElevatedButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const UpcomingSessionsPage()),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.cardColor,
                  foregroundColor: colorScheme.primary,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20)),
                ),
                child: Text(AppLocalizations.of(context)?.view ?? 'View'),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAccessGrid(double screenWidth) {
    return GridView.count(
      crossAxisCount: screenWidth > 600 ? 3 : 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      childAspectRatio: screenWidth > 600 ? 1.15 : 1.0,
      children: [
        Builder(
          builder: (context) {
            final l10n = AppLocalizations.of(context);
            return _QuickCard(
              icon: Icons.calendar_today,
              title: l10n?.scheduleSession ?? 'Schedule Session',
              subtitle: l10n?.bookAppointment ?? 'Book Appointment',
              iconColor: Colors.blue,
              onTap: () => _openFeature('Schedule session'),
            );
          },
        ),
        Builder(
          builder: (context) {
            final l10n = AppLocalizations.of(context);
            return _QuickCard(
              icon: Icons.psychology,
              title: l10n?.mentalHealth ?? 'Mental Health',
              subtitle: l10n?.takeAssessment ?? 'Take Assessment',
              iconColor: _Palette.primary,
              onTap: () => _openFeature('Mental Health'),
            );
          },
        ),
        Builder(
          builder: (context) {
            final l10n = AppLocalizations.of(context);
            return _QuickCard(
              icon: Icons.person_outline,
              title: l10n?.expertConnect ?? 'Expert Connect',
              subtitle: l10n?.findCounsellor ?? 'Find Counsellor',
              iconColor: Colors.purple,
              onTap: () => _openFeature('Expert Connect'),
            );
          },
        ),
        Builder(
          builder: (context) {
            final l10n = AppLocalizations.of(context);
            return _QuickCard(
              icon: Icons.self_improvement,
              title: l10n?.meditation ?? 'Meditation',
              subtitle: l10n?.startSession ?? 'Start Session',
              iconColor: Colors.teal,
              onTap: () => _openFeature('Meditation'),
            );
          },
        ),
        Builder(
          builder: (context) {
            final l10n = AppLocalizations.of(context);
            return _QuickCard(
              icon: Icons.note_alt_outlined,
              title: l10n?.wellnessJournal ?? 'Wellness Journal',
              subtitle: l10n?.findJournals ?? 'Find Journals',
              iconColor: Colors.indigo,
              onTap: () => _openFeature('Wellness Journal'),
            );
          },
        ),
        Builder(
          builder: (context) {
            final l10n = AppLocalizations.of(context);
            return _QuickCard(
              icon: Icons.groups_outlined,
              title: l10n?.supportGroups ?? 'Support Groups',
              subtitle: l10n?.joinCommunity ?? 'Join Community',
              iconColor: Colors.blueGrey,
              onTap: () => _openFeature('Support Groups'),
            );
          },
        ),
      ],
    );
  }

  Widget _buildFooter() {
    final theme = Theme.of(context);
    
    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        border: Border(
          top: BorderSide(
            color: theme.brightness == Brightness.dark
                ? Colors.white.withOpacity(0.12)
                : _Palette.border,
          ),
        ),
      ),
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Builder(
            builder: (context) {
              final l10n = AppLocalizations.of(context);
              return _FooterItem(
                icon: Icons.description,
                label: l10n?.termsShort ?? 'T&C',
                onTap: () => _openSimplePage(const TermsPage()),
              );
            },
          ),
          Builder(
            builder: (context) {
              final l10n = AppLocalizations.of(context);
              return _FooterItem(
                icon: Icons.lock,
                label: l10n?.privacyShort ?? 'Privacy',
                onTap: () => _openSimplePage(const PrivacyPage()),
              );
            },
          ),
          Builder(
            builder: (context) {
              final l10n = AppLocalizations.of(context);
              return _FooterItem(
                icon: Icons.rule,
                label: l10n?.guidelines ?? 'Guidelines',
                onTap: () => _openFeature('Guidelines'),
              );
            },
          ),
          Builder(
            builder: (context) {
              final l10n = AppLocalizations.of(context);
              return _FooterItem(
                icon: Icons.info_outline,
                label: l10n?.aboutShort ?? 'About',
                onTap: () => _openSimplePage(const AboutPage()),
              );
            },
          ),
        ],
      ),
    );
  }

  Drawer _buildDrawer(int profileCompletion) {
    final theme = Theme.of(context);
    final username = _displayName;
    return Drawer(
      backgroundColor: theme.scaffoldBackgroundColor,
      child: Container(
        color: theme.scaffoldBackgroundColor,
        width: MediaQuery.of(context).size.width *
            (MediaQuery.of(context).size.width > 600 ? 0.3 : 0.85),
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(color: _Palette.primary),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: _Palette.accent,
                    child: Text(
                      username.isNotEmpty ? username[0].toUpperCase() : 'U',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        InkWell(
                          onTap: () {
                            Navigator.pop(context);
                            _openProfile();
                          },
                          child: Text(
                            _formatNameForDisplay(username),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              fontSize: 16,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Profile Completion: $profileCompletion%',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: (profileCompletion.clamp(0, 100)) / 100,
                            backgroundColor: Colors.white24,
                            color: _Palette.accent,
                            minHeight: 6,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            _drawerTile(context, AppLocalizations.of(context)?.dashboard ?? 'Dashboard', Icons.home, _navigateToDashboard),
            _drawerTile(context, AppLocalizations.of(context)?.connectCounsellor ?? 'Connect with Counsellor', Icons.chat, _openChatbot),
            _drawerTile(
              context,
              AppLocalizations.of(context)?.historyCenter ?? 'History Center',
              Icons.history,
              () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const HistoryCenterPage())),
            ),
            _drawerTile(context, AppLocalizations.of(context)?.myWellnessPlan ?? 'My Wellness Plan', Icons.insights,
                () => _openFeature('My Wellness Plan')),
            _drawerTile(
                context, AppLocalizations.of(context)?.myJournal ?? 'My Journal', Icons.book, () => _openFeature('My Journal')),
            _drawerTile(context, AppLocalizations.of(context)?.schedule ?? 'Schedule', Icons.calendar_today,
                () => _openFeature('Schedule')),
            _drawerTile(context, AppLocalizations.of(context)?.professionalGuidance ?? 'Professional Guidance', Icons.medical_services,
                () => _openFeature('Professional Guidance')),
            _drawerTile(
              context,
              AppLocalizations.of(context)?.settings ?? 'Settings',
              Icons.settings,
              () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsPage()),
              ),
            ),
            const Divider(),
            _drawerTile(context, AppLocalizations.of(context)?.aboutUs ?? 'About Us', Icons.info,
                () => _openSimplePage(const AboutPage())),
            _drawerTile(context, AppLocalizations.of(context)?.termsConditions ?? 'Terms & Conditions', Icons.article,
                () => _openSimplePage(const TermsPage())),
            _drawerTile(context, AppLocalizations.of(context)?.privacyPolicy ?? 'Privacy Policy', Icons.lock,
                () => _openSimplePage(const PrivacyPage())),
            _drawerTile(
                context, AppLocalizations.of(context)?.logout ?? 'Logout', Icons.exit_to_app, () async => widget.onLogout()),
          ],
        ),
      ),
    );
  }

  void _openSimplePage(Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  ListTile _drawerTile(BuildContext context, String title, IconData icon, VoidCallback onTap) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return ListTile(
      leading: Icon(icon, color: colorScheme.primary),
      title: Text(
        title,
        style: TextStyle(color: colorScheme.onSurface),
      ),
      onTap: () {
        Navigator.pop(context);
        onTap();
      },
    );
  }
}

class _QuickCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color? iconColor;
  final VoidCallback onTap;

  const _QuickCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    return Card(
      color: theme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: theme.brightness == Brightness.dark
              ? Colors.white.withOpacity(0.12)
              : _Palette.border,
          width: 1,
        ),
      ),
      elevation: 1,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: theme.brightness == Brightness.dark
                      ? colorScheme.primary.withOpacity(0.2)
                      : _Palette.soft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  size: 28,
                  color: iconColor ?? colorScheme.secondary,
                ),
              ),
              const SizedBox(height: 8),
              Flexible(
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Flexible(
                child: Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.onSurface.withOpacity(0.7),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FooterItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _FooterItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        width: 64,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: colorScheme.primary,
              size: 20,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class WellnessExtras extends StatelessWidget {
  final ValueChanged<String> onOpenFeature;

  const WellnessExtras({super.key, required this.onOpenFeature});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Builder(
            builder: (context) {
              final theme = Theme.of(context);
              final colorScheme = theme.colorScheme;
              return Card(
                color: theme.cardColor,
                elevation: 6,
                shape:
                    RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => onOpenFeature('Advanced Care Support'),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: theme.brightness == Brightness.dark
                                ? colorScheme.primary.withOpacity(0.2)
                                : _Palette.soft,
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: (theme.brightness == Brightness.dark
                                        ? colorScheme.primary.withOpacity(0.2)
                                        : _Palette.soft)
                                    .withOpacity(0.6),
                                blurRadius: 12,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Icon(
                            Icons.health_and_safety,
                            color: colorScheme.primary,
                            size: 30,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppLocalizations.of(context)?.advancedCareSupport ?? 'Advanced Care Support',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                AppLocalizations.of(context)?.professionalGuidanceWhenNeeded ?? 'Professional guidance when you need it',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: colorScheme.onSurface.withOpacity(0.7),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right, color: colorScheme.onSurface.withOpacity(0.7)),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth > 600;
              final left = _buildInsightCard(
                  context: context,
                  onTap: () => onOpenFeature('Insights & Reports'));
              final right = _buildBoosterCard(
                  context: context,
                  onTap: () => onOpenFeature('MindCare Booster'));
              if (isWide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: left),
                    const SizedBox(width: 12),
                    Expanded(child: right),
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: left),
                  const SizedBox(width: 12),
                  Expanded(child: right),
                ],
              );
            },
          ),
          const SizedBox(height: 8),
          Builder(
            builder: (context) {
              final theme = Theme.of(context);
              final colorScheme = theme.colorScheme;
              final l10n = AppLocalizations.of(context);
              return Card(
                color: theme.cardColor,
                elevation: 6,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n?.rechargeRoom ?? 'Recharge Room',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _RechargePill(
                            icon: Icons.self_improvement,
                            label: l10n?.breathing ?? 'Breathing',
                            onTap: () => onOpenFeature('Breathing'),
                          ),
                          const SizedBox(width: 20),
                          _RechargePill(
                            icon: Icons.music_note,
                            label: l10n?.music ?? 'Music',
                            onTap: () => onOpenFeature('Music'),
                          ),
                          const SizedBox(width: 20),
                          _RechargePill(
                            icon: Icons.record_voice_over,
                            label: l10n?.affirmations ?? 'Affirmations',
                            onTap: () => onOpenFeature('Affirmations'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildInsightCard({required BuildContext context, required VoidCallback onTap}) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    return InkWell(
      onTap: onTap,
      child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: theme.brightness == Brightness.dark
                ? Colors.white.withOpacity(0.12)
                : _Palette.border,
          ),
        ),
        elevation: 3,
        color: theme.cardColor,
        child: SizedBox(
          height: 160,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF2E7D32),
                  borderRadius: BorderRadius.circular(16),
                ),
                child:
                    const Icon(Icons.insights, size: 48, color: Colors.white),
              ),
              const SizedBox(height: 12),
              Text(
                AppLocalizations.of(context)?.insightsReports ?? 'Insights & Reports',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: colorScheme.onSurface,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBoosterCard({required BuildContext context, required VoidCallback onTap}) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    return InkWell(
      onTap: onTap,
      child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: theme.brightness == Brightness.dark
                ? Colors.white.withOpacity(0.12)
                : _Palette.border,
          ),
        ),
        elevation: 3,
        color: theme.cardColor,
        child: SizedBox(
          height: 160,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF667eea).withOpacity(0.4),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    )
                  ],
                ),
                child: const Icon(Icons.bolt, size: 52, color: Colors.white),
              ),
              const SizedBox(height: 12),
              Text(
                AppLocalizations.of(context)?.mindcareBooster ?? 'MindCare Booster',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: colorScheme.onSurface,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RechargePill extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _RechargePill({
    required this.icon,
    required this.label,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: theme.brightness == Brightness.dark
                ? colorScheme.primary.withOpacity(0.2)
                : _Palette.soft,
            child: Icon(icon, color: colorScheme.primary, size: 26),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(color: colorScheme.onSurface.withOpacity(0.7)),
          ),
        ],
      ),
    );
  }
}

class FloatingChatWidget extends StatelessWidget {
  final VoidCallback onTap;

  const FloatingChatWidget({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 64,
        height: 64,
        decoration: const BoxDecoration(
          color: Color(0xFF25D366),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 10,
              offset: Offset(2, 4),
            ),
          ],
        ),
        child: const Center(
          child: Icon(Icons.headset_mic, size: 28, color: Colors.white),
        ),
      ),
    );
  }
}

class ChatWithCounsellorPage extends StatefulWidget {
  const ChatWithCounsellorPage({super.key});

  @override
  State<ChatWithCounsellorPage> createState() => _ChatWithCounsellorPageState();
}

class _ChatWithCounsellorPageState extends State<ChatWithCounsellorPage>
    with SingleTickerProviderStateMixin, LocalizedWidgetMixin {
  final ApiClient _api = ApiClient();
  final _uuid = const Uuid();
  String _currentFlow = 'questionnaire';
  int _currentQuestionIndex = 0;
  bool _checkingExistingChat = true;
  Map<String, dynamic>? _activeChat;
  final List<Question> _questions = [
    Question(
      text: 'What type of concern are you experiencing?',
      options: [
        'Work stress',
        'Relationship issues',
        'Anxiety',
        'Family problems',
        'Others',
      ],
    ),
    Question(
      text: 'How long have you been feeling this way?',
      options: [
        'Less than a week',
        '1-2 weeks',
        '2-4 weeks',
        'More than a month',
        'Others',
      ],
    ),
    Question(
      text: 'What would help you most right now?',
      options: [
        'Someone to talk to',
        'Coping strategies',
        'Understanding my feelings',
        'Immediate support',
        'Others',
      ],
    ),
  ];

  final List<String?> _answers = [null, null, null];
  final TextEditingController _othersController = TextEditingController();
  bool _showOthersInput = false;

  bool _showGreeting = true;

  final List<ChatMessage> _chatMessages = [];
  final TextEditingController _chatInputController = TextEditingController();
  final FocusNode _chatInputFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  bool _sendingMessage = false;
  final Set<String> _sentClientMessageIds = {}; // Track sent message IDs to skip echoes

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );
    _animationController.forward();
    _checkForExistingChat();
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted && _showGreeting) {
        setState(() => _showGreeting = false);
      }
    });
  }

  Future<void> _checkForExistingChat() async {
    try {
      final chatList = await _api.getChatList();

      // Find active, inactive, or queued chat (not completed or cancelled)
      final activeChat = chatList.firstWhere(
        (chat) =>
            chat['status'] == 'active' ||
            chat['status'] == 'inactive' ||
            chat['status'] == 'queued',
        orElse: () => <String, dynamic>{},
      );

      if (mounted && activeChat.isNotEmpty) {
        setState(() {
          _activeChat = activeChat;
          _checkingExistingChat = false;
          // Skip questionnaire and go directly to chat
          _currentFlow = 'chat';
          _showGreeting = false;

          // Load existing messages
          _loadChatMessages();

          // Immediately check status in case chat was already completed
          Future.delayed(const Duration(milliseconds: 200), () {
            if (mounted && _activeChat != null) {
              _checkChatStatusOnly();
            }
          });

          // Connect WebSocket if chat is active (only if not already failed)
          // Allow WebSocket connection for inactive chats too (will be reactivated when user sends message)
          if ((activeChat['status'] == 'active' ||
                  activeChat['status'] == 'inactive') &&
              !_webSocketConnectionFailed) {
            _connectWebSocket();
          }

          _startMessagePolling(); // Keep polling as fallback

          // Add counsellor connected stamp if chat is already active
          if (activeChat['status'] == 'active') {
            final counsellorName = activeChat['counsellor_name']?.toString() ?? 'Counsellor';
            final now = DateTime.now();
            final timeStr = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
            // Check if we already have a connection stamp
            final hasConnectionStamp = _chatMessages.any((msg) => 
              msg.isSystem && msg.text.contains('connected'));
            if (!hasConnectionStamp) {
              Future.delayed(const Duration(milliseconds: 300), () {
                if (mounted) {
                  _addSystemMessage('$counsellorName connected at $timeStr');
                }
              });
            }
          }

          // Add welcome message from counselor if chat is active and no messages yet
          if (activeChat['status'] == 'active' && _chatMessages.isEmpty) {
            Future.delayed(const Duration(milliseconds: 500), () {
              if (mounted) {
                _addCounsellorMessage(
                  "Hello! I'm here to support you. How can I help you today?",
                );
              }
            });
          } else if (activeChat['status'] == 'inactive') {
            // Chat is inactive, show message that user can continue
            Future.delayed(const Duration(milliseconds: 500), () {
              if (mounted) {
                _addCounsellorMessage(
                  "This chat was paused due to inactivity. Send a message to continue the conversation.",
                );
              }
            });
          } else if (activeChat['status'] == 'queued') {
            // Chat is queued, show waiting message
            Future.delayed(const Duration(milliseconds: 500), () {
              if (mounted) {
                _addCounsellorMessage(
                  "Your chat request has been received. A counselor will connect with you shortly. Thank you for your patience.",
                );
              }
            });
          }
        });
      } else if (mounted) {
        setState(() {
          _checkingExistingChat = false;
        });
      }
    } catch (e) {
      // If error, just proceed with normal flow
      if (mounted) {
        setState(() {
          _checkingExistingChat = false;
        });
      }
    }
  }

  Timer? _messagePollTimer;
  WebSocketChannel? _webSocketChannel;
  StreamSubscription? _webSocketSubscription;
  bool _isConnectingWebSocket = false;
  bool _webSocketConnectionFailed = false;

  void _closeWebSocket() {
    try {
      _webSocketSubscription?.cancel();
      _webSocketSubscription = null;
    } catch (e) {
      // Ignore errors during cleanup
    }
    try {
      _webSocketChannel?.sink.close();
      _webSocketChannel = null;
    } catch (e) {
      // Ignore errors during cleanup
    }
  }

  @override
  void dispose() {
    _closeWebSocket();
    _messagePollTimer?.cancel();
    _messagePollTimer = null;
    _othersController.dispose();
    _chatInputController.dispose();
    _chatInputFocusNode.dispose();
    _scrollController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  void _selectOption(int questionIndex, String option) {
    setState(() {
      _answers[questionIndex] = option;
      _showOthersInput = option == 'Others';
      if (option != 'Others') _othersController.clear();
    });
    if (option != 'Others') {
      Future.delayed(const Duration(milliseconds: 400), _moveToNextQuestion);
    }
  }

  void _moveToNextQuestion() {
    if (_currentQuestionIndex < _questions.length - 1) {
      setState(() {
        _currentQuestionIndex++;
        _showOthersInput = false;
      });
    } else {
      setState(() => _currentFlow = 'actions');
    }
  }

  void _continueFromOthers() {
    if (_othersController.text.trim().isNotEmpty) {
      _answers[_currentQuestionIndex] = _othersController.text.trim();
      _moveToNextQuestion();
    }
  }

  Future<void> _startChat() async {
    // Check if there's already an active, inactive, or queued chat
    if (_activeChat != null &&
        (_activeChat!['status'] == 'active' ||
            _activeChat!['status'] == 'inactive' ||
            _activeChat!['status'] == 'queued')) {
      // Go directly to chat if already exists
      setState(() => _currentFlow = 'chat');
      _loadChatMessages();
      // Connect WebSocket if chat is active or inactive (will be reactivated when user sends message)
      if ((_activeChat!['status'] == 'active' ||
              _activeChat!['status'] == 'inactive') &&
          !_webSocketConnectionFailed) {
        _connectWebSocket(); // Connect WebSocket if chat is active or inactive
      }
      _startMessagePolling(); // Keep polling as fallback
      return;
    }

    // Create new chat request
    try {
      final initialMessage = _answers.join(', ').trim();
      final chatData = await _api.createChat(
        initialMessage: initialMessage.isNotEmpty ? initialMessage : null,
      );

      if (mounted) {
        setState(() {
          _activeChat = chatData;
          _currentFlow = 'chat';
          _chatMessages.clear();
        });

        // Add initial message to UI if provided
        if (initialMessage.isNotEmpty) {
          _chatMessages.add(ChatMessage(text: initialMessage, isUser: true));
        }

        // Load existing messages if chat is already active or inactive
        if (chatData['status'] == 'active' ||
            chatData['status'] == 'inactive') {
          _loadChatMessages();
          if (!_webSocketConnectionFailed) {
            _connectWebSocket(); // Connect WebSocket for real-time messaging
          }
          _startMessagePolling(); // Keep polling as fallback
        } else {
          // Chat is queued
          Future.delayed(const Duration(milliseconds: 500), () {
            if (mounted) {
              _addCounsellorMessage(
                "Hello! I'm here to support you. Thank you for sharing your concerns. A counselor will connect with you shortly.",
              );
            }
          });
          // Start polling to check when chat becomes active
          _startMessagePolling();
        }
      }
    } catch (e) {
      if (mounted) {
        showErrorSnackBar(context, 'Failed to start chat: ${e.toString()}');
      }
    }
  }

  Future<void> _loadChatMessages() async {
    if (_activeChat == null) return;
    final chatId = _activeChat!['id'];
    if (chatId == null) return;

    try {
      print('[User Chat] Loading messages from database for chat $chatId');
      // Clear existing messages before loading to prevent showing stale data
      if (mounted) {
        setState(() {
          _chatMessages.clear();
        });
      }
      final messages = await _api.getChatMessages(chatId as int);
      print('[User Chat] Received ${messages.length} messages from API');

      if (mounted) {
        // FIXED: Deduplicate within the API response itself using message_id
        // This prevents filtering out valid messages that happen to have the same text
        final seenMessageIds = <int>{};
        final seenClientMessageIds = <String>{};
        final deduplicatedMessages = <Map<String, dynamic>>[];

        for (var msg in messages) {
          final msgId =
              msg['id'] != null ? int.tryParse(msg['id'].toString()) : null;
          final clientMsgId = msg['client_message_id']?.toString();

          // Use message_id for deduplication (most reliable)
          if (msgId != null) {
            if (seenMessageIds.contains(msgId)) {
              print('[User Chat] Skipping duplicate by message_id: $msgId');
              continue;
            }
            seenMessageIds.add(msgId);
          } else if (clientMsgId != null) {
            // Fallback to client_message_id
            if (seenClientMessageIds.contains(clientMsgId)) {
              print(
                  '[User Chat] Skipping duplicate by client_message_id: $clientMsgId');
              continue;
            }
            seenClientMessageIds.add(clientMsgId);
          }

          deduplicatedMessages.add(msg);
        }

        print(
            '[User Chat] Deduplicated: ${messages.length} -> ${deduplicatedMessages.length} messages');

        // Now build ChatMessage objects from deduplicated API response
        final newMessages = <ChatMessage>[];
        for (var msg in deduplicatedMessages) {
          final text = msg['text']?.toString() ?? '';
          final isUser = msg['is_user'] == true;
          final timestampStr = msg['created_at']?.toString() ?? '';
          final timestamp = timestampStr.isNotEmpty
              ? DateTime.tryParse(timestampStr) ?? DateTime.now()
              : DateTime.now();

          newMessages.add(ChatMessage(
            text: text,
            isUser: isUser,
            timestamp: timestamp,
          ));
        }

        print('[User Chat] Adding ${newMessages.length} messages from API');

        // FIXED: Replace all messages from API, not just add new ones
        // This ensures we show all messages from the database
        // Preserve system messages (stamps) when reloading
        final systemMessages = _chatMessages.where((m) => m.isSystem).toList();
        setState(() {
          _chatMessages.clear();
          _chatMessages.addAll(newMessages);
          // Re-add system messages (stamps) after loading regular messages
          _chatMessages.addAll(systemMessages);
          _chatMessages.sort((a, b) => a.timestamp.compareTo(b.timestamp));
        });

        // Add connection stamp if chat is active and we don't have one yet
        if (_activeChat != null && _activeChat!['status'] == 'active') {
          final hasConnectionStamp = _chatMessages.any((msg) => 
            msg.isSystem && msg.text.contains('connected'));
          if (!hasConnectionStamp) {
          final counsellorName = _activeChat!['counsellor_name']?.toString() ?? 'Counsellor';
          final startedAt = _activeChat!['started_at'];
          DateTime stampTime;
          if (startedAt != null) {
            try {
              // Parse UTC time and convert to local timezone automatically
              stampTime = DateTime.parse(startedAt.toString()).toLocal();
            } catch (e) {
              stampTime = DateTime.now();
            }
          } else {
            stampTime = DateTime.now();
          }
            final timeStr = _formatTime(stampTime);
            setState(() {
              _chatMessages.add(ChatMessage(
                text: '$counsellorName connected at $timeStr',
                isUser: false,
                isSystem: true,
                timestamp: stampTime,
              ));
              _chatMessages.sort((a, b) => a.timestamp.compareTo(b.timestamp));
            });
          }
        }

        print('[User Chat] Total messages after load: ${_chatMessages.length}');
        _scrollToBottom();
      }
    } catch (e) {
      print('[User Chat] Error loading messages: $e');
      // Silently fail - messages will be loaded via polling
    }
  }

  void _startMessagePolling() {
    // Keep polling as fallback, but prefer WebSocket
    _messagePollTimer?.cancel();
    
    // Poll more frequently (every 1 second) when chat is active to detect completion quickly
    final isActive = _activeChat != null && 
        (_activeChat!['status'] == 'active' || _activeChat!['status'] == 'inactive');
    final pollingInterval = isActive 
        ? const Duration(seconds: 1)  // Check every 1 second when active
        : const Duration(seconds: 5);  // Check every 5 seconds when not active
    
    _messagePollTimer = Timer.periodic(pollingInterval, (timer) {
      if (mounted && _activeChat != null) {
        final chatId = _activeChat!['id'];
        if (chatId != null) {
          // Always check status, but only fetch messages if WebSocket is not connected
          if (_webSocketChannel != null && !_webSocketConnectionFailed) {
            // WebSocket is connected - only check status
            _checkChatStatusOnly();
          } else {
            // WebSocket not connected - check status and fetch messages
            _checkForNewMessages();
          }
        } else {
          timer.cancel();
        }
      } else {
        timer.cancel();
      }
    });
  }
  
  Future<void> _checkChatStatusOnly() async {
    if (_activeChat == null) return;
    final chatId = _activeChat!['id'];
    if (chatId == null) return;
    
    try {
      print('[User Chat] Checking chat status for chat $chatId');
      final chatList = await _api.getChatList();
      final currentChat = chatList.firstWhere(
        (chat) => chat['id'] == chatId,
        orElse: () => <String, dynamic>{},
      );
      
      if (currentChat.isNotEmpty) {
        final previousStatus = _activeChat!['status']?.toString() ?? '';
        final currentStatus = currentChat['status']?.toString() ?? '';
        
        print('[User Chat] Status check: previous="$previousStatus", current="$currentStatus"');
        
        // Check if chat became completed (counsellor ended it)
        if (currentStatus == 'completed' && previousStatus != 'completed') {
          print('[User Chat] Chat completed by counsellor!');
          if (mounted) {
            setState(() {
              _activeChat = currentChat;
            });
            // Add disconnect stamp
            final now = DateTime.now();
            final timeStr = _formatTime(now);
            final hasDisconnectStamp = _chatMessages.any((msg) => 
              msg.isSystem && msg.text.contains('disconnected'));
            if (!hasDisconnectStamp) {
              _addSystemMessage('Chat disconnected at $timeStr');
            }
            // Close WebSocket and stop polling
            _closeWebSocket();
            _messagePollTimer?.cancel();
            _messagePollTimer = null;
            
            // Automatically show rating dialog when session is completed
            _showRatingDialogForCompletedSession(chatId);
          }
        } else if (currentStatus != previousStatus) {
          // Update status if it changed
          if (mounted) {
            setState(() {
              _activeChat = currentChat;
            });
          }
        }
      }
    } catch (e) {
      print('[User Chat] Error checking chat status: $e');
    }
  }

  Future<void> _showRatingDialogForCompletedSession(int chatId) async {
    if (!mounted) return;
    
    // Show rating dialog - it will return true if rating was submitted, false if skipped
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => RatingDialog(
        sessionId: chatId,
        sessionType: 'chat',
        onSubmit: (rating, feedback) async {
          try {
            await _api.submitSessionRating(
              sessionId: chatId,
              rating: rating,
              feedback: feedback,
            );
            if (mounted) {
              // Return true to indicate rating was submitted successfully
              Navigator.pop(context, true);
              showSuccessSnackBar(context, 'Thank you for your feedback!');
            }
          } catch (e) {
            if (mounted) {
              // Handle "already rated" error gracefully - treat as success
              final errorMessage = e.toString().toLowerCase();
              if (errorMessage.contains('already rated') || 
                  errorMessage.contains('you have already rated')) {
                // Rating was already submitted, close dialog and return true
                Navigator.pop(context, true);
                showSuccessSnackBar(context, 'Thank you for your feedback!');
              } else {
                // Keep dialog open on error so user can retry
                showErrorSnackBar(context, 'Failed to submit rating: $e');
              }
            }
          }
        },
      ),
    );
    
    // After rating dialog is closed (submitted or skipped), close chat page and return to homepage
    // Use a small delay to ensure dialog is fully dismissed before navigating
    if (mounted) {
      await Future.delayed(const Duration(milliseconds: 300));
      if (mounted) {
        // Close chat screen and return to homepage (dashboard)
        // Navigate back to home screen (first route) to ensure we're on the dashboard
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    }
  }

  void _connectWebSocket() {
    // Prevent multiple connection attempts
    if (_isConnectingWebSocket || _webSocketConnectionFailed) return;

    if (_activeChat == null) return;
    final chatId = _activeChat!['id'];
    if (chatId == null) return;

    // Connect if chat is active or inactive (will be reactivated when user sends message)
    if (_activeChat!['status'] != 'active' &&
        _activeChat!['status'] != 'inactive') {
      return;
    }

    // Don't connect if we're not authenticated (will throw error)
    // The API client will throw an error if not authenticated, which we'll catch

    _isConnectingWebSocket = true;

    // Close existing connection if any (safely)
    _closeWebSocket();

    // Connect to WebSocket (async, so we need to handle it properly)
    _api.connectChatWebSocket(chatId as int).then((channel) {
      if (!mounted) {
        channel.sink.close();
        _isConnectingWebSocket = false;
        return;
      }

      _webSocketChannel = channel;
      _isConnectingWebSocket = false;
      _webSocketConnectionFailed = false; // Reset failure flag on success

      // Listen for incoming messages
      _webSocketSubscription = channel.stream.listen(
        (data) {
          try {
            final messageData = jsonDecode(data);
            print(
                '[User Chat] Received WebSocket message: ${messageData.toString()}');

            // CRITICAL: Handle ACK messages first (ignore them - they're just confirmations)
            // ACK messages should never be processed as chat messages
            if (messageData['type'] == 'ack') {
              print('[User Chat] Received ACK (type=ack), ignoring completely');
              return;
            }

            // Handle errors
            if (messageData['error'] != null) {
              final errorMsg = messageData['error'].toString();
              if (mounted) {
                // Don't show error for messages we already sent (optimistic updates)
                if (!errorMsg.contains('Failed to process message') ||
                    !_chatMessages.any((m) =>
                        m.text == _chatInputController.text && m.isUser)) {
                  showErrorSnackBar(context, errorMsg);
                }
              }
              return;
            }

            // STRICT TYPE CHECK: Only process chat messages with type "message" or "chat_message"
            // Backend sends: type "message" via chat_message handler, type "chat_message" via group broadcast
            final messageType = messageData['type']?.toString() ?? '';

            // CRITICAL: Explicitly check for non-chat types and skip them
            if (messageType == 'ack') {
              print('[User Chat] Ignoring ACK message (already handled above)');
              return;
            }

            if (messageType == 'chat_status_update') {
              print('[User Chat] Received chat_status_update message');
              final newStatus = messageData['new_status']?.toString();
              
              // Check if chat became completed
              if (newStatus == 'completed' && mounted && _activeChat != null) {
                print('[User Chat] Chat completed via WebSocket status update');
                final previousStatus = _activeChat!['status']?.toString() ?? '';
                if (previousStatus != 'completed') {
                  setState(() {
                    _activeChat = {
                      ..._activeChat!,
                      'status': 'completed',
                    };
                  });
                  // Add disconnect stamp
                  final now = DateTime.now();
                  final timeStr = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
                  final hasDisconnectStamp = _chatMessages.any((msg) => 
                    msg.isSystem && msg.text.contains('disconnected'));
                  if (!hasDisconnectStamp) {
                    _addSystemMessage('Chat disconnected at $timeStr');
                  }
                  // Close WebSocket and stop polling
                  _closeWebSocket();
                  _messagePollTimer?.cancel();
                  _messagePollTimer = null;
                }
                return;
              }
              
              if (newStatus == 'active' && mounted) {
                // Check if we need to add connection stamp
                final hasConnectionStamp = _chatMessages.any((msg) => 
                  msg.isSystem && msg.text.contains('connected'));
                if (!hasConnectionStamp && _activeChat != null) {
                  final counsellorName = _activeChat!['counsellor_name']?.toString() ?? 'Counsellor';
                  final now = DateTime.now();
                  final timeStr = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
                  setState(() {
                    _chatMessages.add(ChatMessage(
                      text: '$counsellorName connected at $timeStr',
                      isUser: false,
                      isSystem: true,
                      timestamp: now,
                    ));
                    _chatMessages.sort((a, b) => a.timestamp.compareTo(b.timestamp));
                  });
                  _scrollToBottom();
                }
                // Update chat status
                setState(() {
                  _activeChat = {
                    ..._activeChat!,
                    'status': 'active',
                  };
                });
              }
              return;
            }

            // Only process messages with type "message" or "chat_message"
            // Also allow messages without type for backward compatibility
            if (messageType.isNotEmpty &&
                messageType != 'message' &&
                messageType != 'chat_message') {
              print(
                  '[User Chat] Ignoring unknown message type: "$messageType" (expected: message, chat_message, or empty)');
              print('[User Chat] Full message data: $messageData');
              return;
            }

            print(
                '[User Chat] Processing message with type: "$messageType" (valid chat message type)');

            final messageText = messageData['message']?.toString() ?? '';

            // Skip if message is empty
            if (messageText.isEmpty) {
              print('[User Chat] Empty message received, skipping');
              return;
            }

            final isUser = messageData['is_user'] == true;
            final timestampStr = messageData['timestamp']?.toString() ?? '';
            final timestamp = timestampStr.isNotEmpty
                ? DateTime.tryParse(timestampStr) ?? DateTime.now()
                : DateTime.now();
            final messageId = messageData['message_id']?.toString();
            final clientMessageId = messageData['client_message_id']?.toString();

            if (messageText.isNotEmpty && mounted) {
              // CRITICAL: Use client_message_id to detect echoes of our own messages
              // If this is an echo of a message we just sent (same client_message_id), skip it
              if (clientMessageId != null && _sentClientMessageIds.contains(clientMessageId)) {
                print(
                    '[User Chat] ✗ ECHO - Skipping echo of our own message: "$messageText" | client_message_id: $clientMessageId');
                // Remove from tracking set after a delay to prevent memory leak
                Future.delayed(const Duration(seconds: 5), () {
                  _sentClientMessageIds.remove(clientMessageId);
                });
                return;
              }
              
              // CRITICAL: Always show messages from different senders
              // Only skip duplicates from the same sender (optimistic update case)
              bool alreadyExists = false;
              
              // First check: Is this from a different sender? If yes, ALWAYS show it
              final isFromDifferentSender = _chatMessages.isEmpty ||
                  _chatMessages.last.isUser != isUser;
              
              if (isFromDifferentSender) {
                // Message from different sender - ALWAYS add it (recipient should see all new messages)
                print(
                    '[User Chat] ✓ Adding message from DIFFERENT sender: "$messageText" | isUser: $isUser | messageId: $messageId | client_message_id: $clientMessageId');
                setState(() {
                  _chatMessages.add(ChatMessage(
                    text: messageText,
                    isUser: isUser,
                    timestamp: timestamp,
                  ));
                  // Sort messages by timestamp to maintain chronological order
                  _chatMessages
                      .sort((a, b) => a.timestamp.compareTo(b.timestamp));
                });
                print(
                    '[User Chat] Message added. New count: ${_chatMessages.length}');
                _scrollToBottom();
              } else {
                // Same sender - check for duplicates (optimistic update case)
                // Only consider it duplicate if same text from same sender within 2 seconds
                alreadyExists = _chatMessages.any((m) {
                  if (m.text == messageText && m.isUser == isUser) {
                    final timeDiff =
                        (m.timestamp.difference(timestamp).abs().inSeconds);
                    // Only consider it duplicate if within 2 seconds (very close timestamps = same message)
                    if (timeDiff < 2) {
                      print(
                          '[User Chat] Duplicate detected: same text "$messageText" from same sender within ${timeDiff}s');
                      return true;
                    }
                  }
                  return false;
                });

                if (!alreadyExists) {
                  print(
                      '[User Chat] ✓ Adding NEW message: "$messageText" | isUser: $isUser | messageId: $messageId | client_message_id: $clientMessageId | timestamp: $timestamp');
                  print(
                      '[User Chat] Current message count: ${_chatMessages.length}');
                  setState(() {
                    _chatMessages.add(ChatMessage(
                      text: messageText,
                      isUser: isUser,
                      timestamp: timestamp,
                    ));
                    // Sort messages by timestamp to maintain chronological order
                    _chatMessages
                        .sort((a, b) => a.timestamp.compareTo(b.timestamp));
                  });
                  print(
                      '[User Chat] Message added. New count: ${_chatMessages.length}');
                  _scrollToBottom();
                } else {
                  print(
                      '[User Chat] ✗ DUPLICATE - Skipping: "$messageText" | isUser: $isUser | messageId: $messageId | client_message_id: $clientMessageId');
                }
              }
            } else {
              print(
                  '[User Chat] ✗ SKIPPING - messageText empty or not mounted: messageText="$messageText", mounted=$mounted');
            }
          } catch (e) {
            print('[User Chat] Error parsing WebSocket message: $e');
            print('[User Chat] Raw data: $data');
          }
        },
        onError: (error) {
          // WebSocket error - fallback to polling
          if (mounted) {
            _isConnectingWebSocket = false;
            _webSocketConnectionFailed = true;
            _startMessagePolling();
          }
        },
        onDone: () {
          // WebSocket closed - check status immediately (counsellor might have ended chat)
          if (mounted && _activeChat != null) {
            print('[User Chat] WebSocket closed, checking status immediately');
            _checkChatStatusOnly();
          }
          
          // WebSocket closed - only reconnect if chat is still active or inactive
          if (mounted &&
              _activeChat != null &&
              (_activeChat!['status'] == 'active' ||
                  _activeChat!['status'] == 'inactive')) {
            _isConnectingWebSocket = false;
            // Don't auto-reconnect if connection failed before
            if (!_webSocketConnectionFailed) {
              Future.delayed(const Duration(seconds: 2), () {
                if (mounted &&
                    _activeChat != null &&
                    (_activeChat!['status'] == 'active' ||
                        _activeChat!['status'] == 'inactive')) {
                  _connectWebSocket();
                }
              });
            } else {
              // Use polling as fallback
              _startMessagePolling();
            }
          }
        },
        cancelOnError: false,
      );
    }).catchError((error) {
      // If WebSocket fails, silently fallback to polling
      // Don't log errors as they're expected if WebSocket isn't available
      if (mounted) {
        _isConnectingWebSocket = false;
        _webSocketConnectionFailed = true;
        _startMessagePolling();
      }
    }, test: (error) {
      // Catch all errors silently
      return true;
    });
  }

  Future<void> _checkForNewMessages() async {
    if (_activeChat == null) return;
    final chatId = _activeChat!['id'];
    if (chatId == null) return;

    try {
      // Also check if chat status changed to active or inactive
      final chatList = await _api.getChatList();
      final currentChat = chatList.firstWhere(
        (chat) => chat['id'] == chatId,
        orElse: () => <String, dynamic>{},
      );

      bool statusChanged = false;
      final previousStatus = _activeChat!['status']?.toString() ?? '';
      final currentStatus = currentChat['status']?.toString() ?? '';
      
      // CRITICAL: Check for completed status FIRST, regardless of other conditions
      // This ensures we detect completion even if chat is not in active/inactive state
      if (currentChat.isNotEmpty && currentStatus == 'completed' && previousStatus != 'completed') {
        print('[User Chat] Chat completed by counsellor!');
        statusChanged = true;
        if (mounted) {
          setState(() {
            _activeChat = currentChat;
          });
          // Add disconnect stamp
          final now = DateTime.now();
          final timeStr = _formatTime(now);
          final hasDisconnectStamp = _chatMessages.any((msg) => 
            msg.isSystem && msg.text.contains('disconnected'));
          if (!hasDisconnectStamp) {
            _addSystemMessage('Chat disconnected at $timeStr');
          }
          // Close WebSocket and stop polling
          _closeWebSocket();
          _messagePollTimer?.cancel();
          _messagePollTimer = null;
          
          // Automatically show rating dialog when session is completed
          _showRatingDialogForCompletedSession(chatId);
        }
        // Don't continue processing if chat is completed
        return;
      }
      
      if (currentChat.isNotEmpty &&
          (currentChat['status'] == 'active' ||
              currentChat['status'] == 'inactive')) {
        // Chat became active or inactive, update status and connect WebSocket
        if (previousStatus != 'active' &&
            previousStatus != 'inactive') {
          statusChanged = true;
          if (mounted) {
            setState(() {
              _activeChat = currentChat;
              _webSocketConnectionFailed =
                  false; // Reset failure flag when chat becomes active/inactive
            });
            
            // Add counsellor connected stamp when chat becomes active
            if (currentStatus == 'active' && previousStatus == 'queued') {
              final counsellorName = currentChat['counsellor_name']?.toString() ?? 'Counsellor';
              final now = DateTime.now();
              final timeStr = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
              _addSystemMessage('$counsellorName connected at $timeStr');
            }
            
            // Load all messages when chat becomes active/inactive
            _loadChatMessages();
            // Connect WebSocket for real-time messaging (only if not already failed)
            if (!_webSocketConnectionFailed) {
              _connectWebSocket();
            }
          }
        }

        // Also check if chat became inactive (from active)
        if (currentChat['status'] == 'inactive' &&
            _activeChat!['status'] == 'active') {
          statusChanged = true;
          if (mounted) {
            setState(() {
              _activeChat = currentChat;
            });
            // Show message that chat is inactive
            _addCounsellorMessage(
              "This chat was paused due to inactivity. Send a message to continue the conversation.",
            );
          }
        }

        // Check if chat became active (from inactive)
        if (currentChat['status'] == 'active' &&
            _activeChat!['status'] == 'inactive') {
          statusChanged = true;
          if (mounted) {
            setState(() {
              _activeChat = currentChat;
            });
            // Chat reactivated, user can continue
          }
        }
      }

      // Only fetch messages if status didn't change (to avoid duplicate load)
      if (!statusChanged) {
        final messages = await _api.getChatMessages(chatId as int);
        if (mounted) {
          // Use Set for efficient deduplication
          final existingMessages = {
            for (var msg in _chatMessages) '${msg.text}_${msg.isUser}'
          };

          final newMessages = <ChatMessage>[];
          for (var msg in messages) {
            final msgText = msg['text']?.toString() ?? '';
            final isUser = msg['is_user'] == true;
            final timestampStr = msg['created_at']?.toString() ?? '';
            final timestamp = timestampStr.isNotEmpty
                ? DateTime.tryParse(timestampStr) ?? DateTime.now()
                : DateTime.now();
            final key = '${msgText}_$isUser';

            if (!existingMessages.contains(key)) {
              newMessages.add(ChatMessage(
                text: msgText,
                isUser: isUser,
                timestamp: timestamp,
              ));
            }
          }

          if (newMessages.isNotEmpty) {
            setState(() {
              _chatMessages.addAll(newMessages);
              // Sort messages by timestamp to maintain chronological order
              _chatMessages.sort((a, b) => a.timestamp.compareTo(b.timestamp));
            });
            _scrollToBottom();
          }
        }
      }
    } catch (e) {
      // Silently fail - polling will continue
    }
  }

  Future<void> _startCall() async {
    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: Colors.white,
        title: const Row(
          children: [
            Icon(Icons.phone, color: _Palette.primary),
            SizedBox(width: 8),
            Text('Call Counsellor'),
          ],
        ),
        content: const Text(
          'A counsellor will call you shortly. Please make sure you\'re in a comfortable and private space.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: _Palette.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Start Call'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      // Show loading indicator
      if (mounted) {
        showSuccessSnackBar(context, 'Connecting to counsellor...');
      }

      // Verify backend connectivity first (with auto-detection)
      print('[Call] Checking backend connectivity...');
      final isBackendHealthy = await ApiClient.checkBackendHealth(autoRetry: true);
      if (!isBackendHealthy) {
        // Try one more time with forced re-detection
        print('[Call] Attempting to re-detect backend port...');
        await ApiClient.refreshBackendPort();
        final retryHealthy = await ApiClient.checkBackendHealth(autoRetry: false);
        if (!retryHealthy && mounted) {
          final baseUrl = ApiClient.base.replaceAll('/api', '');
          final platform = defaultTargetPlatform == TargetPlatform.android 
              ? 'Android emulator' 
              : 'device';
          showErrorSnackBar(
            context,
            'Cannot connect to backend server. Please ensure:\n\n'
            '1. Backend is running (tried multiple ports automatically)\n'
            '2. CORS is enabled on the backend\n'
            '3. No firewall is blocking the connection\n'
            '4. You are logged in and have a valid authentication token\n\n'
            'Note: Running on $platform. If using emulator, backend should be at http://10.0.2.2:<port> instead of localhost.\n'
            'Current detected URL: $baseUrl',
          );
        }
        if (!retryHealthy) return;
      }
      print('[Call] Backend is reachable, creating call...');

      // Create the call (voice call by default)
      final callData = await _api.createCall(callType: 'voice');

      if (!mounted) return;

      final callId = callData['id'] as int?;
      if (callId == null) {
        showErrorSnackBar(context, 'Failed to create call: Invalid response');
        return;
      }

      final counsellorName = callData['counsellor_name'] as String?;

      // Navigate to call screen
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AudioCallScreen(
            callId: callId,
            isCaller: true, // User is the caller
            counsellorName: counsellorName,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        String errorMessage;
        if (e.toString().contains('wallet')) {
          errorMessage = 'Insufficient wallet balance. Please add minutes to your wallet.';
        } else if (e.toString().contains('Cannot connect to backend')) {
          // Extract the error message from ApiClientException
          errorMessage = e.toString().replaceAll('ApiClientException: ', '');
        } else {
          errorMessage = 'Failed to start call: ${e.toString()}';
        }
        showErrorSnackBar(context, errorMessage);
      }
    }
  }

  Future<void> _sendMessage() async {
    final text = _chatInputController.text.trim();
    if (text.isEmpty || _sendingMessage || _activeChat == null) return;

    final chatId = _activeChat!['id'];
    if (chatId == null) return;

    // If chat is inactive, it will be reactivated when message is sent
    // Update status optimistically if inactive
    if (_activeChat!['status'] == 'inactive') {
      setState(() {
        _activeChat = {
          ..._activeChat!,
          'status': 'active', // Optimistically update status
        };
      });
    }

    setState(() => _sendingMessage = true);
    _chatInputController.clear();

    // Add message to UI immediately for better UX
    String? clientMessageId;
    if (mounted) {
      // Generate unique ID for deduplication BEFORE adding to UI
      clientMessageId = _uuid.v4();
      // Track this ID so we can skip the echo when it comes back
      _sentClientMessageIds.add(clientMessageId);
      
      setState(() {
        _chatMessages.add(ChatMessage(text: text, isUser: true));
      });
      _scrollToBottom();
    }

    try {
      // Try WebSocket first if connected
      if (_webSocketChannel != null && !_webSocketConnectionFailed) {
        try {
          // Use the same clientMessageId we generated above
          print(
              '[User Chat] Sending via WebSocket with client_message_id: $clientMessageId');
          _webSocketChannel!.sink.add(jsonEncode({
            'message': text,
            'client_message_id':
                clientMessageId, // Include for server-side deduplication
          }));
          // Wait a moment to see if we get an error response
          await Future.delayed(const Duration(milliseconds: 500));
          if (mounted) {
            setState(() => _sendingMessage = false);
            // Check status after sending message (counsellor might have ended chat)
            _checkChatStatusOnly();
          }
          return;
        } catch (e) {
          // WebSocket failed, fallback to API
          _webSocketConnectionFailed = true;
          _closeWebSocket();
          _startMessagePolling();
        }
      }

      // Fallback to API
      await _api.sendChatMessage(chatId as int, text);
      if (mounted) {
        setState(() => _sendingMessage = false);
        // Check status after sending message (counsellor might have ended chat)
        _checkChatStatusOnly();
      }
    } catch (e) {
      // Remove message from UI if send failed
      if (mounted) {
        setState(() {
          _chatMessages.removeWhere((m) => m.text == text && m.isUser);
          _sendingMessage = false;
        });
        showErrorSnackBar(context, 'Failed to send message: ${e.toString()}');
        // Re-add message to input
        _chatInputController.text = text;
      }
    }
  }

  Future<void> _endChat() async {
    // Confirm before ending
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('End Chat Session?'),
        content: const Text(
          'Are you sure you want to end this chat session? You will be asked to rate your experience.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('End Chat'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      // Show rating dialog when ending chat
      if (_activeChat != null && _activeChat!['id'] != null) {
        final chatId = _activeChat!['id'] as int;

        // Add disconnect stamp
        final now = DateTime.now();
        final timeStr = _formatTime(now);
        _addSystemMessage('Chat disconnected at $timeStr');

        // End the chat session on the backend (this will notify the counsellor)
        try {
          await _api.endSession(chatId);
          print('[User Chat] Chat session ended successfully: $chatId');
        } catch (e) {
          print('[User Chat] Error ending chat session: $e');
          // Handle "already completed" error gracefully - don't show error
          final errorMessage = e.toString().toLowerCase();
          if (errorMessage.contains('cannot be ended') && 
              (errorMessage.contains('completed') || errorMessage.contains('already'))) {
            // Session is already completed, which is fine - continue without showing error
            print('[User Chat] Session already completed - continuing');
          } else {
            // Only show error for other types of failures
            if (mounted) {
              showErrorSnackBar(context, 'Note: Failed to end session on server: $e');
            }
          }
        }

        // Close WebSocket connection and stop polling
        _closeWebSocket();
        _messagePollTimer?.cancel();
        _messagePollTimer = null;

        // Show rating dialog - it will close the chat page after submission or skip
        await _showRatingDialogForCompletedSession(chatId);
      }
    }
  }

  void _addCounsellorMessage(String text) {
    setState(() => _chatMessages.add(ChatMessage(text: text, isUser: false)));
    _scrollToBottom();
  }

  void _addSystemMessage(String text) {
    setState(() {
      _chatMessages.add(ChatMessage(text: text, isUser: false, isSystem: true));
    });
    _scrollToBottom();
  }

  String _formatTime(DateTime time) {
    // Convert to local timezone automatically
    final localTime = time.toLocal();
    return '${localTime.hour.toString().padLeft(2, '0')}:${localTime.minute.toString().padLeft(2, '0')}';
  }

  void _scrollToBottom() {
    // Use post-frame callback to ensure widget is fully built and controller is attached
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      if (_scrollController.hasClients) {
        try {
          final position = _scrollController.position;
          // Check if position is valid and has content dimensions
          if (position.hasContentDimensions &&
              position.maxScrollExtent.isFinite) {
            final targetOffset = position.maxScrollExtent;
            // Use jumpTo instead of animateTo to avoid state issues
            _scrollController.jumpTo(targetOffset);
          }
        } catch (e) {
          // Ignore scroll errors - widget might be disposed or not ready
        }
      }
    });
  }

  Widget _buildGreeting() {
    if (_showGreeting) {
      return FadeTransition(
        opacity: _fadeAnimation,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              CircleAvatar(
                radius: 50,
                backgroundColor: Colors.white,
                child: Icon(Icons.sentiment_satisfied_alt,
                    size: 40, color: _Palette.primary),
              ),
              SizedBox(height: 24),
              Text(
                'Hello! 👋',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: _Palette.text,
                ),
              ),
              SizedBox(height: 12),
              Text(
                "I'm here to help you today",
                style: TextStyle(fontSize: 18, color: _Palette.subtext),
              ),
            ],
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _buildQuestionnaire() {
    if (_currentFlow != 'questionnaire') return const SizedBox.shrink();

    return FadeTransition(
      opacity: _fadeAnimation,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(
                    color: _Palette.primary,
                    blurRadius: 20,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _questions[_currentQuestionIndex].text,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: _Palette.text,
                    ),
                  ),
                  const SizedBox(height: 20),
                  ..._questions[_currentQuestionIndex].options.map((option) {
                    final isSelected =
                        _answers[_currentQuestionIndex] == option;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: InkWell(
                        onTap: () =>
                            _selectOption(_currentQuestionIndex, option),
                        borderRadius: BorderRadius.circular(16),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 16),
                          decoration: BoxDecoration(
                            color: isSelected ? _Palette.primary : _Palette.bg,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isSelected
                                  ? _Palette.primary
                                  : Colors.transparent,
                              width: 2,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isSelected
                                        ? _Palette.primary
                                        : Colors.grey[400]!,
                                    width: 2,
                                  ),
                                  color: isSelected
                                      ? _Palette.primary
                                      : Colors.transparent,
                                ),
                                child: isSelected
                                    ? const Icon(Icons.check,
                                        size: 16, color: Colors.white)
                                    : null,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  option,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: isSelected
                                        ? FontWeight.w600
                                        : FontWeight.normal,
                                    color: Colors.grey[800],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                  if (_showOthersInput) ...[
                    const SizedBox(height: 16),
                    TextField(
                      controller: _othersController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: 'Please describe your concern...',
                        filled: true,
                        fillColor: _Palette.bg,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(
                              color: _Palette.primary, width: 2),
                        ),
                        contentPadding: const EdgeInsets.all(16),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _continueFromOthers,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _Palette.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                        ),
                        child: const Text(
                          'Continue',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _questions.length,
                (index) => Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: _currentQuestionIndex == index ? 24 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _currentQuestionIndex >= index
                        ? _Palette.primary
                        : Colors.grey[300],
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    if (_currentFlow != 'actions') return const SizedBox.shrink();

    return FadeTransition(
      opacity: _fadeAnimation,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircleAvatar(
                radius: 50,
                backgroundColor: Colors.white,
                child: Icon(Icons.sentiment_satisfied_alt,
                    size: 40, color: _Palette.primary),
              ),
              const SizedBox(height: 32),
              const Text(
                'Thank you for sharing!',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: _Palette.text,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'How would you like to connect?',
                style: TextStyle(fontSize: 16, color: _Palette.subtext),
              ),
              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                height: 70,
                child: ElevatedButton(
                  onPressed: _startChat,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _Palette.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Text(
                        '🗨️ Chat with Us',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 70,
                child: ElevatedButton(
                  onPressed: _startCall,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: _Palette.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: const BorderSide(color: _Palette.primary, width: 2),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Text(
                        '📞 Call with Us',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChatInterface() {
    if (_currentFlow != 'chat') return const SizedBox.shrink();

    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.all(16),
            itemCount: _chatMessages.length,
            itemBuilder: (context, index) =>
                _buildChatBubble(_chatMessages[index]),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: const BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 6,
                offset: Offset(0, -2),
              ),
            ],
          ),
          child: SafeArea(
            child: Row(
              children: [
                Expanded(
                  child: Focus(
                    onKeyEvent: (node, event) {
                      // Handle Enter key to send message (without Shift)
                      if (event is KeyDownEvent &&
                          event.logicalKey == LogicalKeyboardKey.enter &&
                          !HardwareKeyboard.instance.isShiftPressed) {
                        _sendMessage();
                        return KeyEventResult.handled;
                      }
                      return KeyEventResult.ignored;
                    },
                    child: TextField(
                      controller: _chatInputController,
                      focusNode: _chatInputFocusNode,
                      maxLines: null,
                      textInputAction: TextInputAction.send,
                      enabled: _activeChat != null && _activeChat!['status'] != 'completed',
                      decoration: InputDecoration(
                        hintText: _activeChat != null && _activeChat!['status'] == 'completed'
                            ? 'Chat session ended'
                            : 'Type your message...',
                        filled: true,
                        fillColor: _Palette.bg,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 12),
                      ),
                      onSubmitted: (_) {
                        if (_activeChat != null && _activeChat!['status'] != 'completed') {
                          _sendMessage();
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(
                    color: _Palette.primary,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    onPressed: _sendMessage,
                    icon: const Icon(Icons.send, color: Colors.white, size: 20),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildChatBubble(ChatMessage message) {
    final isUser = message.isUser;
    
    // System messages (stamps) are centered
    if (message.isSystem) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.info_outline, size: 16, color: Colors.grey[600]),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        message.text,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[700],
                          fontStyle: FontStyle.italic,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }
    
    // Regular chat messages
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser)
            const CircleAvatar(
              backgroundColor: _Palette.primary,
              child: Icon(Icons.sentiment_satisfied_alt, color: Colors.white),
            ),
          if (!isUser) const SizedBox(width: 8),
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: isUser ? _Palette.primary : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(20),
                  topRight: const Radius.circular(20),
                  bottomLeft: Radius.circular(isUser ? 20 : 0),
                  bottomRight: Radius.circular(isUser ? 0 : 20),
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: isUser
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: [
                  Text(
                    message.text,
                    style: TextStyle(
                      fontSize: 15,
                      color: isUser ? Colors.white : Colors.grey[800],
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatTime(message.timestamp),
                    style: TextStyle(
                      fontSize: 10,
                      color: isUser
                          ? Colors.white70
                          : Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isUser) const SizedBox(width: 8),
          if (isUser)
            const CircleAvatar(
              backgroundColor: _Palette.primary,
              child: Icon(Icons.person, color: Colors.white),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Connect with Counsellor',
          style: TextStyle(fontWeight: FontWeight.w600, color: Colors.black),
        ),
        backgroundColor: _Palette.primary,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        leading: _currentFlow == 'chat'
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () async {
                  // Back button should only navigate back, NOT end the chat
                  // Only the "End Chat" button should end the session and show rating
                  print('[User Chat] Back button pressed - navigating back (chat NOT ended)');
                  
                  try {
                    // Close WebSocket connection (but don't end the session)
                    _closeWebSocket();
                    _messagePollTimer?.cancel();
                    _messagePollTimer = null;
                  } catch (e) {
                    print('[User Chat] Error closing WebSocket on back button: $e');
                  }

                  // Simply navigate back without ending the chat
                  if (mounted) {
                    Navigator.pop(context, false); // false = don't refresh wallet (chat still active)
                  }
                },
              )
            : null,
        actions: _currentFlow == 'chat'
            ? [
                IconButton(
                  icon: const Icon(Icons.call_end, color: Colors.red),
                  tooltip: 'End Chat',
                  onPressed: () async {
                    // Confirm before ending
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('End Chat Session?'),
                        content: const Text(
                          'Are you sure you want to end this chat session? You will be asked to rate your experience.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('Cancel'),
                          ),
                          ElevatedButton(
                            onPressed: () => Navigator.pop(context, true),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('End Chat'),
                          ),
                        ],
                      ),
                    );

                    if (confirm == true && mounted) {
                      // Actually end the chat session via API
                      if (_activeChat != null && _activeChat!['id'] != null) {
                        final chatId = _activeChat!['id'] as int;
                        final chatStatus = _activeChat!['status'] as String?;

                        try {
                          // Close WebSocket connection
                          _closeWebSocket();
                          _messagePollTimer?.cancel();
                          _messagePollTimer = null;

                          // End the session via API
                          bool sessionEnded = false;
                          String? currentStatus = chatStatus;
                          if (chatStatus == 'active' || chatStatus == 'inactive') {
                            try {
                              final result = await _api.endSession(chatId);
                              print('[User Chat] Chat $chatId ended successfully: $result');
                              
                              // Check if session was already ended - if so, refresh chat status from backend
                              if (result['status'] == 'already_ended' || result['status'] == 'ended') {
                                // Refresh chat list to get updated status
                                try {
                                  final chatList = await _api.getChatList();
                                  final updatedChat = chatList.firstWhere(
                                    (c) => c['id'] == chatId,
                                    orElse: () => <String, dynamic>{},
                                  );
                                  if (updatedChat.isNotEmpty && mounted) {
                                    setState(() {
                                      _activeChat = updatedChat;
                                      currentStatus = updatedChat['status'] as String?;
                                    });
                                    print('[User Chat] Refreshed chat status to: $currentStatus');
                                  }
                                } catch (e) {
                                  print('[User Chat] Error refreshing chat status: $e');
                                  // Fallback: assume it's completed if session was already ended
                                  if (mounted && _activeChat != null) {
                                    setState(() {
                                      _activeChat!['status'] = 'completed';
                                      currentStatus = 'completed';
                                    });
                                  }
                                }
                              } else {
                                // Normal case: update chat status to completed
                                if (mounted && _activeChat != null) {
                                  setState(() {
                                    _activeChat!['status'] = 'completed';
                                    currentStatus = 'completed';
                                  });
                                }
                              }
                              
                              sessionEnded = true;
                              // Small delay to ensure backend has processed the status change
                              await Future.delayed(const Duration(milliseconds: 500));
                            } catch (e) {
                              print('[User Chat] Error calling endSession API: $e');
                              if (mounted) {
                                showErrorSnackBar(
                                    context, 'Failed to end chat: ${e.toString()}');
                                // Still show rating dialog even if ending failed
                              }
                            }
                          } else if (chatStatus == 'completed') {
                            sessionEnded = true;
                          }

                          // Show rating dialog if chat was active, inactive, or completed
                          // Only show if session was successfully ended or already completed
                          if (sessionEnded || currentStatus == 'completed' ||
                              currentStatus == 'inactive') {
                            // Show rating dialog
                            await showDialog(
                              context: context,
                              barrierDismissible: false,
                              builder: (context) => RatingDialog(
                                sessionId: chatId,
                                sessionType: 'chat',
                                onSubmit: (rating, feedback) async {
                                  try {
                                    await _api.submitSessionRating(
                                      sessionId: chatId,
                                      rating: rating,
                                      feedback: feedback,
                                    );
                                    if (mounted) {
                                      showSuccessSnackBar(context,
                                          'Thank you for your feedback!');
                                    }
                                  } catch (e) {
                                    if (mounted) {
                                      // Handle "already rated" error gracefully - treat as success
                                      final errorMessage = e.toString().toLowerCase();
                                      if (errorMessage.contains('already rated') || 
                                          errorMessage.contains('you have already rated')) {
                                        // Rating was already submitted, just close dialog silently
                                        // or show a success message
                                        showSuccessSnackBar(context,
                                            'Thank you for your feedback!');
                                      } else {
                                        showErrorSnackBar(
                                            context, 'Failed to submit rating: $e');
                                      }
                                    }
                                  }
                                },
                              ),
                            );
                          }
                        } catch (e) {
                          print('[User Chat] Error ending chat: $e');
                          if (mounted) {
                            showErrorSnackBar(
                                context, 'Failed to end chat: ${e.toString()}');
                          }
                        }
                      }

                      // Close chat screen and return to dashboard
                      if (mounted) {
                        // Navigate back to home screen (first route) to ensure we're on the dashboard
                        Navigator.of(context).popUntil((route) => route.isFirst);
                      }
                    }
                  },
                ),
              ]
            : null,
      ),
      body: _checkingExistingChat
          ? const Center(child: CircularProgressIndicator())
          : AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: _showGreeting
                  ? _buildGreeting()
                  : _currentFlow == 'questionnaire'
                      ? _buildQuestionnaire()
                      : _currentFlow == 'actions'
                          ? _buildActionButtons()
                          : _buildChatInterface(),
            ),
    );
  }
}

class Question {
  final String text;
  final List<String> options;

  Question({required this.text, required this.options});
}

class ChatMessage {
  final String text;
  final bool isUser;
  final bool isSystem;
  final DateTime timestamp;

  ChatMessage({
    required this.text,
    required this.isUser,
    this.isSystem = false,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}

class ProfilePage extends StatefulWidget {
  final Map<String, dynamic> initialProfile;

  const ProfilePage({super.key, required this.initialProfile});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> with LocalizedWidgetMixin {
  final _formKey = GlobalKey<FormState>();
  bool genderExpanded = false;
  String? selectedGender;


  late TextEditingController _nameCtrl;
  late TextEditingController _nicknameCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _ageCtrl;
  String _gender = '';
  File? _photo;
  XFile? _pickedFile; // Store XFile for web compatibility
  Uint8List? _photoBytes; // Store bytes for web image display
  String? _existingPhotoUrl;
  final ImagePicker _picker = ImagePicker();
  
  // Country code selector for phone
  final List<Map<String, String>> _dialCodes = const [
    {'country': 'US', 'code': '+1', 'name': 'United States'},
    {'country': 'UK', 'code': '+44', 'name': 'United Kingdom'},
    {'country': 'AU', 'code': '+61', 'name': 'Australia'},
    {'country': 'IN', 'code': '+91', 'name': 'India'},
    {'country': 'AE', 'code': '+971', 'name': 'UAE'},
    {'country': 'CA', 'code': '+1', 'name': 'Canada'},
    {'country': 'DE', 'code': '+49', 'name': 'Germany'},
    {'country': 'FR', 'code': '+33', 'name': 'France'},
    {'country': 'JP', 'code': '+81', 'name': 'Japan'},
    {'country': 'CN', 'code': '+86', 'name': 'China'},
  ];
  Map<String, String> _selectedDial = const {'country': 'IN', 'code': '+91', 'name': 'India'};

   Widget genderOption(String value) {
  return InkWell(
    onTap: () {
      setState(() {
        selectedGender = value;
        _gender = value;
        genderExpanded = false;
      });
    },
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Text(value),
    ),
  );
}
  
  @override
  void initState() {
    super.initState();
    _nameCtrl =
        TextEditingController(text: widget.initialProfile['full_name'] ?? '');
    _nicknameCtrl =
        TextEditingController(text: widget.initialProfile['nickname'] ?? '');
    _emailCtrl =
        TextEditingController(text: widget.initialProfile['email'] ?? '');
    // Parse phone number to extract country code if present
    final phoneValue = widget.initialProfile['phone'] ?? '';
    _phoneCtrl = TextEditingController();
    if (phoneValue.toString().isNotEmpty) {
      if (phoneValue.toString().startsWith('+')) {
        // Extract country code from phone number
        bool codeFound = false;
        for (final dial in _dialCodes) {
          if (phoneValue.toString().startsWith(dial['code']!)) {
            _selectedDial = dial;
            // Remove country code from phone number
            final phoneWithoutCode = phoneValue.toString().substring(dial['code']!.length).trim();
            _phoneCtrl.text = phoneWithoutCode.replaceAll(RegExp(r'[^0-9]'), '');
            codeFound = true;
            break;
          }
        }
        if (!codeFound) {
          // If no matching country code found, use default and extract digits
          _phoneCtrl.text = phoneValue.toString().replaceAll(RegExp(r'[^0-9]'), '');
        }
      } else {
        // No country code, just extract digits
        _phoneCtrl.text = phoneValue.toString().replaceAll(RegExp(r'[^0-9]'), '');
      }
    }
    _ageCtrl = TextEditingController(
      text: widget.initialProfile['age'] != null
          ? '${widget.initialProfile['age']}'
          : '',
    );
    _gender = widget.initialProfile['gender'] ?? '';
    selectedGender = _gender.isNotEmpty ? _gender : null;
    _existingPhotoUrl = widget.initialProfile['profile_photo'] as String?;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _nicknameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _ageCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImageFromCamera() async {
    try {
      // On web, check if camera is available first
      if (kIsWeb) {
        // For web, ensure we're using camera, not file picker
        // image_picker should use getUserMedia API
        try {
          final picked = await _picker.pickImage(
            source: ImageSource.camera,
            imageQuality: 85,
            maxWidth: 2048,
            maxHeight: 2048,
          );
          if (picked == null) return;
          
          // Handle web XFile
          final imageBytes = await picked.readAsBytes();
          final fileSize = imageBytes.length;
          const maxSize = 5 * 1024 * 1024; // 5MB
          
          if (fileSize > maxSize) {
            if (mounted) {
              showDialog(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('File Too Large'),
                  content: const Text('Image size exceeds 5MB limit. Please take a new photo.'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('OK'),
                    ),
                  ],
                ),
              );
            }
            return;
          }
          
          setState(() {
            _pickedFile = picked;
            _photoBytes = imageBytes;
            _photo = null;
          });
          return;
        } catch (e) {
          if (mounted) {
            showDialog(
              context: context,
              builder: (_) => AlertDialog(
                title: const Text('Camera Access Required'),
                content: Text('Please allow camera access in your browser settings.\n\nError: $e'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('OK'),
                  ),
                ],
              ),
            );
          }
          return;
        }
      }
      
      // For mobile: Opens the default system camera app
      final picked = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
        maxWidth: 2048,
        maxHeight: 2048,
      );
      if (picked == null) return;
      
      // For mobile platforms, handle File
      final file = File(picked.path);
      
      // Validate file size (5MB limit)
      final fileSize = await file.length();
      const maxSize = 5 * 1024 * 1024; // 5MB
      if (fileSize > maxSize) {
        if (mounted) {
          showDialog(
            context: context,
            builder: (_) => AlertDialog(
              title: const Text('File Too Large'),
              content: const Text('Image size exceeds 5MB limit. Please take a new photo.'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        }
        return;
      }
      
      // Validate file type - ensure it's a valid image
      final extension = picked.path.toLowerCase().split('.').last;
      if (extension != 'jpg' && extension != 'jpeg' && extension != 'png') {
        if (mounted) {
          showDialog(
            context: context,
            builder: (_) => AlertDialog(
              title: const Text('Invalid File Type'),
              content: const Text('Only JPG and PNG images are allowed.'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        }
        return;
      }
      
      setState(() {
        _photo = file;
        _pickedFile = picked;
        _photoBytes = null; // Clear web bytes for mobile
      });
    } catch (e) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Error'),
            content: Text('Failed to capture image: $e\n\nPlease ensure camera permissions are granted.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    }
  }

  Future<void> _pickImageFromGallery() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 2048,
        maxHeight: 2048,
      );
      if (picked == null) return;
      
      // For web, we need to handle XFile differently
      if (kIsWeb) {
        // On web, use XFile directly and read bytes
        final imageBytes = await picked.readAsBytes();
        final fileSize = imageBytes.length;
        const maxSize = 5 * 1024 * 1024; // 5MB
        
        if (fileSize > maxSize) {
          if (mounted) {
            showDialog(
              context: context,
              builder: (_) => AlertDialog(
                title: const Text('File Too Large'),
                content: const Text('Image size exceeds 5MB limit. Please choose a smaller image.'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('OK'),
                  ),
                ],
              ),
            );
          }
          return;
        }
        
        // Validate file type
        final extension = picked.name.toLowerCase().split('.').last;
        if (extension != 'jpg' && extension != 'jpeg' && extension != 'png') {
          if (mounted) {
            showDialog(
              context: context,
              builder: (_) => AlertDialog(
                title: const Text('Invalid File Type'),
                content: const Text('Only JPG and PNG images are allowed.'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('OK'),
                  ),
                ],
              ),
            );
          }
          return;
        }
        
        // Store bytes for display on web
        setState(() {
          _pickedFile = picked;
          _photoBytes = imageBytes;
          _photo = null; // Clear File for web
        });
      } else {
        // For mobile platforms, use File
        final file = File(picked.path);
        
        // Validate file size (5MB limit)
        final fileSize = await file.length();
        const maxSize = 5 * 1024 * 1024; // 5MB
        if (fileSize > maxSize) {
          if (mounted) {
            showDialog(
              context: context,
              builder: (_) => AlertDialog(
                title: const Text('File Too Large'),
                content: const Text('Image size exceeds 5MB limit. Please choose a smaller image.'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('OK'),
                  ),
                ],
              ),
            );
          }
          return;
        }
        
        // Validate file type
        final extension = picked.path.toLowerCase().split('.').last;
        if (extension != 'jpg' && extension != 'jpeg' && extension != 'png') {
          if (mounted) {
            showDialog(
              context: context,
              builder: (_) => AlertDialog(
                title: const Text('Invalid File Type'),
                content: const Text('Only JPG and PNG images are allowed.'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('OK'),
                  ),
                ],
              ),
            );
          }
          return;
        }
        
        setState(() {
          _photo = file;
          _pickedFile = picked;
          _photoBytes = null; // Clear web bytes for mobile
        });
      }
    } catch (e) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Error'),
            content: Text('Failed to pick image: $e'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    }
  }

  void _showPhotoOptions() {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Upload Photo',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: const Text('Take Photo'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImageFromCamera();
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Choose from Gallery'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImageFromGallery();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  InputDecoration _inputDecoration(String label) {
    final theme = Theme.of(context);
    return InputDecoration(
      labelText: label,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: theme.dividerColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: theme.dividerColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: theme.primaryColor, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Colors.red),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Colors.red, width: 2),
      ),
      filled: true,
      fillColor: theme.inputDecorationTheme.fillColor ?? theme.cardColor,
      labelStyle: TextStyle(color: theme.textTheme.bodySmall?.color),
      hintStyle: TextStyle(color: theme.textTheme.bodySmall?.color?.withOpacity(0.6)),
    );
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Show loading indicator
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(),
      ),
    );

    try {
      final api = ApiClient();
      
      // Combine country code with phone number
      final phoneNumber = _phoneCtrl.text.trim().isNotEmpty
          ? '${_selectedDial['code']}${_phoneCtrl.text.trim()}'
          : null;
      
      Map<String, dynamic> result;
      
      // If a photo is selected, use updateProfile (supports photo upload)
      if (_photo != null || _pickedFile != null || _photoBytes != null) {
        dynamic photoFile;
        Uint8List? photoBytes;
        String? photoFileName;
        
        if (kIsWeb) {
          // On web, use XFile or bytes
          if (_photoBytes != null && _pickedFile != null) {
            photoBytes = _photoBytes;
            photoFileName = _pickedFile!.name;
            photoFile = null;
          } else if (_pickedFile != null) {
            photoFile = _pickedFile;
            photoBytes = null;
            photoFileName = null;
          }
        } else {
          // On mobile, use File
          photoFile = _photo;
          photoBytes = null;
          photoFileName = null;
        }
        
        result = await api.updateProfile(
          fullName: _nameCtrl.text.trim().isNotEmpty ? _nameCtrl.text.trim() : null,
          nickname: _nicknameCtrl.text.trim().isNotEmpty ? _nicknameCtrl.text.trim() : null,
          phone: phoneNumber,
          age: _ageCtrl.text.trim().isNotEmpty ? int.tryParse(_ageCtrl.text.trim()) : null,
          gender: _gender.isNotEmpty ? _gender : null,
          photoFile: photoFile,
          photoBytes: photoBytes,
          photoFileName: photoFileName,
        );
      } else {
        // No photo selected, use updateUserSettings
        final settings = await api.updateUserSettings(
          fullName: _nameCtrl.text.trim().isNotEmpty ? _nameCtrl.text.trim() : null,
          nickname: _nicknameCtrl.text.trim().isNotEmpty ? _nicknameCtrl.text.trim() : null,
          email: _emailCtrl.text.trim().isNotEmpty ? _emailCtrl.text.trim() : null,
          phone: phoneNumber,
          age: _ageCtrl.text.trim().isNotEmpty ? int.tryParse(_ageCtrl.text.trim()) : null,
          gender: _gender.isNotEmpty ? _gender : null,
        );
        
        result = {
          'full_name': settings.fullName,
          'nickname': settings.nickname,
          'phone': settings.phone,
          'age': settings.age,
          'gender': settings.gender,
          'profile_photo': null,
        };
      }
      
      // Update email separately if needed (email is handled by settings endpoint)
      // This applies to both cases (with or without photo)
      if (_emailCtrl.text.trim().isNotEmpty) {
        try {
          await api.updateUserSettings(
            email: _emailCtrl.text.trim(),
          );
        } catch (e) {
          // Log but don't fail the entire update if email update fails
          print('Warning: Failed to update email: $e');
        }
      }

      if (!mounted) return;
      Navigator.pop(context); // Close loading dialog

      // Update existing photo URL if a new photo was uploaded
      if (result['profile_photo'] != null) {
        _existingPhotoUrl = result['profile_photo'] as String?;
        // Clear local photo after successful upload
        _photo = null;
        _pickedFile = null;
        _photoBytes = null;
      }

      final updated = {
        'full_name': result['full_name'] ?? _nameCtrl.text.trim(),
        'nickname': result['nickname'] ?? _nicknameCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
        'phone': result['phone'] ?? phoneNumber ?? '${_selectedDial['code']}${_phoneCtrl.text.trim()}',
        'age': result['age'] ?? int.tryParse(_ageCtrl.text.trim()),
        'gender': result['gender'] ?? _gender,
        'profile_photo': result['profile_photo'] ?? _existingPhotoUrl,
      };
      
      // Show success message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated successfully!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
      
      Navigator.pop(context, updated);
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context); // Close loading dialog
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Error'),
          content: Text('Failed to update profile: $e'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final completionFields = <String>[
      _nicknameCtrl.text,
      _nameCtrl.text,
      _emailCtrl.text,
      _phoneCtrl.text,
      _ageCtrl.text,
      _gender,
    ];
    final completion =
        completionFields.where((value) => value.trim().isNotEmpty).length;
    final completionPercent =
        ((completion / completionFields.length) * 100).round();

    final displayName = _nicknameCtrl.text.isNotEmpty
        ? _nicknameCtrl.text
        : (_nameCtrl.text.isNotEmpty ? _nameCtrl.text : 'Your Name');

    return Scaffold(
      appBar: AppBar(
        title: Text('My Profile', style: TextStyle(color: Theme.of(context).appBarTheme.foregroundColor)),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        iconTheme: IconThemeData(color: Theme.of(context).appBarTheme.foregroundColor),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
            Stack(
              alignment: Alignment.center,
              children: [
                CircleAvatar(
                  radius: 36,
                  backgroundColor: _Palette.primary,
                  backgroundImage: _photo != null
                      ? FileImage(_photo!) as ImageProvider
                      : (_photoBytes != null
                          ? MemoryImage(_photoBytes!) as ImageProvider
                          : (_existingPhotoUrl != null && _existingPhotoUrl!.isNotEmpty
                              ? NetworkImage(_existingPhotoUrl!) as ImageProvider
                              : null)),
                  child: _photo == null && _photoBytes == null && (_existingPhotoUrl == null || _existingPhotoUrl!.isEmpty)
                      ? Text(
                          displayName.isNotEmpty
                              ? displayName[0].toUpperCase()
                              : 'U',
                          style: const TextStyle(
                              color: Colors.white, fontSize: 20),
                        )
                      : null,
                ),
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: InkWell(
                    onTap: _showPhotoOptions,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                              color: Theme.of(context).shadowColor.withOpacity(0.12),
                              blurRadius: 4),
                        ],
                      ),
                      child: Icon(Icons.camera_alt,
                          size: 18, color: _Palette.primary),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              displayName,
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).textTheme.titleLarge?.color),
            ),
            const SizedBox(height: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Profile Completion: $completionPercent%',
                  style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: completionPercent / 100,
                  color: Theme.of(context).primaryColor,
                  backgroundColor: Theme.of(context).dividerColor,
                ),
              ],
            ),
            const SizedBox(height: 20),
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 8, bottom: 8),
                      child: Text(
                        AppLocalizations.of(context)?.personalInformation ?? 'Personal Information',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: Theme.of(context).textTheme.titleLarge?.color),
                      ),
                    ),
                    TextFormField(
                      controller: _nameCtrl,
                      decoration: _inputDecoration(AppLocalizations.of(context)?.fullName ?? 'Full Name'),
                      textCapitalization: TextCapitalization.words,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z\s]')),
                        LengthLimitingTextInputFormatter(120),
                      ],
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return AppLocalizations.of(context)?.enterName ?? 'Enter name';
                        }
                        if (!RegExp(r'^[A-Za-z\s]+$').hasMatch(value.trim())) {
                          return 'Name can only contain letters and spaces';
                        }
                        if (value.trim().length < 2) {
                          return 'Name must be at least 2 characters';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _nicknameCtrl,
                      decoration: _inputDecoration(
                          AppLocalizations.of(context)?.nicknameShownToCounsellors ?? 'Nickname (shown to counsellors & doctors)'),
                      textCapitalization: TextCapitalization.words,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z]')),
                        LengthLimitingTextInputFormatter(80),
                      ],
                      validator: (value) {
                        if (value != null && value.trim().isNotEmpty) {
                          if (!RegExp(r'^[A-Za-z]+$').hasMatch(value.trim())) {
                            return 'Nickname can only contain alphabets (letters only)';
                          }
                          if (value.trim().length < 2) {
                            return 'Nickname must be at least 2 characters';
                          }
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _ageCtrl,
                      decoration: _inputDecoration(AppLocalizations.of(context)?.age ?? 'Age'),
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(2),
                      ],
                      validator: (value) {
                        if (value != null && value.trim().isNotEmpty) {
                          final age = int.tryParse(value.trim());
                          if (age == null) {
                            return 'Please enter a valid age';
                          }
                          if (age < 1 || age > 99) {
                            return 'Age must be between 1 and 99';
                          }
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                   Builder(
                          builder: (context) {
                            final l10n = AppLocalizations.of(context);
                        
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n?.gender ?? 'Gender',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.grey,
                                  ),
                                ),
                                const SizedBox(height: 6),
                        
                                InkWell(
                                  onTap: () {
                                    setState(() {
                                      genderExpanded = !genderExpanded;
                                    });
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          selectedGender ?? 'Select gender',
                                          style: TextStyle(
                                            color: selectedGender == null
                                                ? Colors.grey
                                                : Colors.black,
                                          ),
                                        ),
                                        Icon(
                                          genderExpanded
                                              ? Icons.keyboard_arrow_up
                                              : Icons.keyboard_arrow_down,
                                          color: Colors.grey,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                        
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  height: genderExpanded ? null : 0,
                                  child: genderExpanded
                                      ? Container(
                                          margin: const EdgeInsets.only(top: 6),
                                          decoration: BoxDecoration(
                                            color: Colors.grey.shade100,
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: Column(
                                            children: [
                                              genderOption('Male'),
                                              genderOption('Female'),
                                              genderOption('Other'),
                                              genderOption('Prefer not to say'),
                                            ],
                                          ),
                                        )
                                      : const SizedBox(),
                                ),
                              ],
                            );
                          },
                        ),
                    Padding(
                      padding: const EdgeInsets.only(top: 18, bottom: 8),
                      child: Text(
                        AppLocalizations.of(context)?.contactDetails ?? 'Contact Details',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: Theme.of(context).textTheme.titleLarge?.color),
                      ),
                    ),
                    TextFormField(
                      controller: _emailCtrl,
                      decoration: _inputDecoration(AppLocalizations.of(context)?.email ?? 'Email'),
                      keyboardType: TextInputType.emailAddress,
                      readOnly: true,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return AppLocalizations.of(context)?.enterEmail ?? 'Enter email';
                        }
                        final trimmedValue = value.trim();
                        // Validate email format - should not allow anything after TLD (e.g., .com)
                        // Pattern: local@domain.tld (nothing after TLD)
                        final emailRegex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
                        if (!emailRegex.hasMatch(trimmedValue)) {
                          return 'Please enter a valid email address';
                        }
                        // Ensure email ends with TLD and nothing after it
                        final parts = trimmedValue.split('@');
                        if (parts.length != 2) {
                          return 'Invalid email format';
                        }
                        final domain = parts[1];
                        final domainParts = domain.split('.');
                        if (domainParts.length < 2) {
                          return 'Invalid email format';
                        }
                        // Check that email ends with TLD (e.g., .com) and nothing after
                        // The regex already ensures this, but double-check
                        final tld = domainParts.last;
                        if (!RegExp(r'^[a-zA-Z]{2,}$').hasMatch(tld)) {
                          return 'Invalid domain extension';
                        }
                        // Ensure no extra characters after TLD
                        if (trimmedValue.contains(' ') || trimmedValue.contains('\t')) {
                          return 'Email cannot contain spaces';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 100,
                          child: DropdownButtonFormField<Map<String, String>>(
                            initialValue: _selectedDial,
                            decoration: _inputDecoration('Code'),
                            isExpanded: true,
                            selectedItemBuilder: (context) {
                              // Show only code in the selected field
                              return _dialCodes.map((c) {
                                return Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    '${c['code']}',
                                    style: TextStyle(
                                      color: Theme.of(context).textTheme.bodyMedium?.color,
                                    ),
                                  ),
                                );
                              }).toList();
                            },
                            items: _dialCodes
                                .map((c) => DropdownMenuItem<Map<String, String>>(
                                      value: c,
                                      child: Text('${c['code']} - ${c['name']}'),
                                    ))
                                .toList(),
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _selectedDial = value);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: _phoneCtrl,
                            decoration: _inputDecoration(AppLocalizations.of(context)?.phoneNumber ?? 'Phone Number'),
                            keyboardType: TextInputType.phone,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(10),
                            ],
                            validator: (value) {
                              if (value != null && value.trim().isNotEmpty) {
                                if (!RegExp(r'^\d+$').hasMatch(value.trim())) {
                                  return 'Phone number can only contain digits';
                                }
                                if (value.trim().length != 10) {
                                  return 'Phone number must be exactly 10 digits';
                                }
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _saveProfile,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Theme.of(context).primaryColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: Text(AppLocalizations.of(context)?.saveChanges ?? 'Save Changes'),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        // Matching the light blue color from the image
        backgroundColor: Color(0xFF7E57C2), 
        title: const Text('About Us', style: TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white), // Back arrow color
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // --- Welcome / Headline Section ---
            const Text(
              'Our Commitment to Mental Wellness',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.blueGrey),
            ),
            const SizedBox(height: 8.0),
            const Text(
              'A brief introduction about your company'
              ' and what drives your mission in providing mental peace and support.',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 24.0),

            // --- Vision Section ---
            _buildInfoCard(
              icon: Icons.lightbulb_outline,
              title: 'Our Vision',
              content: 'To bring mental peace and support through technology and empathy.' 
                  ,
              iconColor: Colors.amber,
            ),

            // --- Approach Section ---
            _buildInfoCard(
              icon: Icons.science_outlined,
              title: 'Our Approach',
              content: 'AI + professional counselling synergy for continuous wellbeing.' 
                  ,
              iconColor: Colors.green,
            ),
            
            // --- Team Section ---
            _buildInfoCard(
              icon: Icons.groups_outlined,
              title: 'Our Team',
              content: 'Certified psychologists, clinical advisors, and wellness coaches.' 
                  ,
              iconColor: Colors.redAccent,
            ),

            // --- Ethics Section ---
            _buildInfoCard(
              icon: Icons.security_outlined,
              title: 'Ethics',
              content: 'Confidentiality, safety, and no forced disclosure.' 
                  ,
              iconColor: Colors.indigo,
            ),

            const SizedBox(height: 32.0),
            const Divider(),

            // --- Contact Info Section (using ListTile for simplicity) ---
            const Padding(
              padding: EdgeInsets.only(bottom: 8.0),
              child: Text(
                'Contact Info',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.email, color: Colors.blue),
              title: const Text('Email'),
              subtitle: const Text('support@example.com'), 
              onTap: () {
                // TODO: Implement logic to open email app (e.g., using url_launcher package)
              },
            ),
            ListTile(
              leading: const Icon(Icons.location_on, color: Colors.blue),
              title: const Text('Location'),
              subtitle: const Text('Hyderabad, India'),
              onTap: () {
                // TODO: Implement logic to open map app (e.g., using url_launcher package)
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Light blue accent color used on the About page app bar.
const Color customBlue = Color(0xFFE3F2FD);

/// Reusable information card for the About page sections.
Widget _buildInfoCard({
  required IconData icon,
  required String title,
  required String content,
  required Color iconColor,
}) {
  return Card(
    margin: const EdgeInsets.symmetric(vertical: 8),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    elevation: 2,
    child: Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  content,
                  style: const TextStyle(fontSize: 14, color: Colors.black87),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class TermsPage extends StatelessWidget {
  const TermsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n?.termsConditions ?? 'Terms & Conditions',
            style: const TextStyle(color: Colors.white)),
        backgroundColor: Color(0xFF7E57C2),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            _SectionTitle('Welcome to Soul Support'),
            _BodyText(
              'Soul Support is a mental health and wellness support platform designed '
              'to provide self-help tools, guided meditation, emotional support, and '
              'access to professional resources. By using this app, you agree to the '
              'terms outlined below.',
            ),

            _SectionTitle('Medical Disclaimer'),
            _BodyText(
              'Soul Support does not provide medical advice, diagnosis, or treatment. '
              'All content is for informational and supportive purposes only. Always '
              'seek professional medical or mental health advice when needed. '
              'In case of emergency, contact local emergency services immediately.',
            ),

            _SectionTitle('User Eligibility'),
            _BodyText(
              'You must be at least 13 years old to use Soul Support. If you are under '
              '18, parental or guardian consent is required.',
            ),

            _SectionTitle('User Responsibilities'),
            _BodyText(
              'You agree to use Soul Support respectfully and responsibly. You must not '
              'post harmful, abusive, illegal, or misleading content or misuse the '
              'platform in any way.',
            ),

            _SectionTitle('Privacy & Data'),
            _BodyText(
              'Your privacy is important to us. Personal data is handled securely and '
              'in accordance with our Privacy Policy. We do not sell your personal data '
              'to third parties.',
            ),

            _SectionTitle('Crisis Support'),
            _BodyText(
              'Soul Support is not an emergency service. If you are experiencing severe '
              'distress, suicidal thoughts, or immediate danger, please contact local '
              'emergency services or a mental health helpline immediately.',
            ),

            _SectionTitle('Limitation of Liability'),
            _BodyText(
              'Soul Support is not responsible for decisions made based on the app’s '
              'content. Use of the platform is at your own risk.',
            ),

            _SectionTitle('Changes to Terms'),
            _BodyText(
              'We may update these Terms & Conditions at any time. Continued use of the '
              'app indicates acceptance of the updated terms.',
            ),

            SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
class _BodyText extends StatelessWidget {
  final String text;
  const _BodyText(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 14,
        height: 1.6,
        color: Colors.grey.shade800,
      ),
    );
  }
}

/// 🔹 Section Title Widget
class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Color(0xFF1A1B41),
        ),
      ),

    );
  }
}


class PrivacyPage extends StatelessWidget {
 
  const PrivacyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title:
            const Text('Privacy Policy', style: TextStyle(color: Colors.white)),
        backgroundColor: Color(0xFF7E57C2),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
       body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            _TitleText('Effective Date'),
            _BodyText('This Privacy Policy is effective from the date you start using the Soul Support application.'),

            SizedBox(height: 16),
            _TitleText('1. Introduction'),
            _BodyText(
              'Soul Support values your privacy and is committed to protecting your personal and mental wellness information. '
              'This policy explains how your data is collected, used, stored, and protected while using our services.',
            ),

            SizedBox(height: 16),
            _TitleText('2. Information We Collect'),
            _BodyText(
              'We may collect personal details such as name, email, age, and optional profile information. '
              'We also collect wellness-related data like mood check-ins, journal entries, session usage, and app interactions.',
            ),

            SizedBox(height: 16),
            _TitleText('3. How We Use Your Data'),
            _BodyText(
              'Your data is used to provide personalized wellness support, track emotional trends, '
              'improve app functionality, and connect you with professional support when needed.',
            ),

            SizedBox(height: 16),
            _TitleText('4. Data Security'),
            _BodyText(
              'All data is securely stored using encryption and access controls. '
              'Only authorized personnel can access sensitive information.',
            ),

            SizedBox(height: 16),
            _TitleText('5. Data Sharing'),
            _BodyText(
              'Soul Support does not sell or rent your personal data. '
              'Information may only be shared when legally required or to ensure user safety.',
            ),

            SizedBox(height: 16),
            _TitleText('6. Emergency Disclosure'),
            _BodyText(
              'If there is a serious risk to your safety or others, limited information may be shared with emergency services '
              'to provide immediate help.',
            ),

            SizedBox(height: 16),
            _TitleText('7. Your Rights'),
            _BodyText(
              'You can update your profile, request data deletion, or contact us regarding any privacy concerns at any time.',
            ),

            SizedBox(height: 16),
            _TitleText('8. Children’s Privacy'),
            _BodyText(
              'Soul Support is not intended for children under the age of 13. '
              'We do not knowingly collect data from children.',
            ),

            SizedBox(height: 16),
            _TitleText('9. Policy Updates'),
            _BodyText(
              'This Privacy Policy may be updated periodically. '
              'Any changes will be reflected inside the application.',
            ),

            SizedBox(height: 16),
            _TitleText('10. Contact Us'),
            _BodyText(
              'If you have any questions or concerns regarding privacy, please contact us at:\n'
              'support@soulsupport.app',
            ),

            SizedBox(height: 24),
            Center(
              child: Text(
                'Your privacy and mental well-being matter to us 💜',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF7E57C2),
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
class _TitleText extends StatelessWidget {
  final String text;
  const _TitleText(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: Color(0xFF1A1B41),
      ),
    );
  }
}