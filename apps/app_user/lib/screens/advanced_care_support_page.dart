import 'dart:async';
import 'package:flutter/material.dart';
import 'package:common/api/api_client.dart';

import 'doctor_profiles_page.dart';
import 'chat_history_viewer.dart';

class AdvancedCareSupportPage extends StatefulWidget {
  const AdvancedCareSupportPage({super.key});

  @override
  State<AdvancedCareSupportPage> createState() =>
      _AdvancedCareSupportPageState();
}

class _AdvancedCareSupportPageState extends State<AdvancedCareSupportPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Advanced Care Support'),
        backgroundColor: _Palette.primary,
        elevation: 0,
      ),
      backgroundColor: _Palette.bg,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Header Section
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: _Palette.primary,
                borderRadius:
                    BorderRadius.vertical(bottom: Radius.circular(24)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Professional Guidance When You Need It',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Connect with specialized healthcare professionals for comprehensive mental health support and treatment.',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white70,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const DoctorProfilesPage()),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: _Palette.primary,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Book Appointment',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            // Information Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Doctors follow-up widget (shows next follow-up if any)
                  const DoctorsFollowUpWidget(),

                  const SizedBox(height: 12),
                  const Text(
                    'Why Choose Our Program',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: _Palette.text,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildFeatureCard(
                    'Licensed Professionals',
                    'All therapists and counselors are fully licensed and certified.',
                    Icons.verified_user,
                  ),
                  const SizedBox(height: 12),
                  _buildFeatureCard(
                    'Confidential & Secure',
                    'Your privacy is our priority with HIPAA-compliant security.',
                    Icons.security,
                  ),
                  const SizedBox(height: 12),
                  _buildFeatureCard(
                    'Flexible Scheduling',
                    'Book appointments at times that work for your schedule.',
                    Icons.schedule,
                  ),
                  const SizedBox(height: 12),
                  _buildFeatureCard(
                    'Evidence-Based Treatment',
                    'Proven therapeutic approaches backed by research.',
                    Icons.science,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureCard(String title, String description, IconData icon) {
    return Card(
      color: _Palette.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _Palette.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: _Palette.primary,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: _Palette.text,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: const TextStyle(
                      fontSize: 13,
                      color: _Palette.subtext,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DoctorsFollowUpWidget extends StatefulWidget {
  const DoctorsFollowUpWidget({super.key});

  @override
  State<DoctorsFollowUpWidget> createState() => _DoctorsFollowUpWidgetState();
}

class _DoctorsFollowUpWidgetState extends State<DoctorsFollowUpWidget> {
  final ApiClient _api = ApiClient();
  Map<String, dynamic>? _nextFollowUp;
  bool _loading = true;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _loadFollowUp();
    // Refresh follow-up data and time-based UI periodically so newly created
    // follow-ups (created by a doctor) appear promptly in the user's view.
    _timer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) {
        // Refresh data from backend
        _loadFollowUp();
        // Also update any time-based UI (badges / joinability)
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadFollowUp() async {
    try {
      final profile = await _api.getProfile();
      if (profile == null) return setState(() => _loading = false);

      final dynamic idRaw = profile['id'];
      final int? userId =
          idRaw is int ? idRaw : int.tryParse(idRaw?.toString() ?? '');

      if (userId == null) return setState(() => _loading = false);

      final list = await _api.getFollowUps(patientId: userId);

      // Filter for upcoming or active follow-ups (within last 60 mins -> upcoming)
      // Logic: show if scheduled_time > now - 1 hour (so we can still join if late)
      final now = DateTime.now();
      final upcoming = list.where((f) {
        final sd = f['scheduled_date'] as String?;
        if (sd == null) return false;
        final dt = DateTime.tryParse(sd);
        if (dt == null) return false;

        // Keep it if it's in the future OR within the "active" window (e.g. started < 60 mins ago)
        final endWindow = dt.add(const Duration(minutes: 60));
        return endWindow.isAfter(now);
      }).toList();

      upcoming.sort((a, b) {
        final da =
            DateTime.tryParse(a['scheduled_date'] ?? '') ?? DateTime.now();
        final db =
            DateTime.tryParse(b['scheduled_date'] ?? '') ?? DateTime.now();
        return da.compareTo(db);
      });

      if (mounted) {
        setState(() {
          _nextFollowUp = upcoming.isNotEmpty ? upcoming.first : null;
          _loading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading follow-ups: $e');
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _joinSession(int doctorId, String doctorName) async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => const Center(child: CircularProgressIndicator()),
      );

      // Create or get chat session
      final chat = await _api.createChat(
        initialMessage: "Joining scheduled follow-up session.",
      );

      if (mounted) Navigator.pop(context); // Dismiss loader

      if (mounted && chat['id'] != null) {
        // Navigate to chat history viewer for now as requested "existing chat flow"
        // Ideally this would be a full ChatScreen
        final chatId = chat['id'];
        Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => ChatHistoryViewer(
                    chatId: chatId,
                    counsellorName: doctorName,
                  )),
        );
      }
    } catch (e) {
      if (mounted) Navigator.pop(context); // Dismiss loader
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to join session: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.only(bottom: 24),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_nextFollowUp == null) {
      return _buildEmptyState(context);
    }

    final followUp = _nextFollowUp!;
    final sdStr = followUp['scheduled_date'] as String?;
    final sd = DateTime.tryParse(sdStr ?? '')?.toLocal() ?? DateTime.now();

    final doctorName =
        followUp['doctor_name'] ?? followUp['doctor_username'] ?? 'Doctor';
    final doctorId = followUp['doctor'] is int
        ? followUp['doctor'] as int
        : int.tryParse(followUp['doctor'].toString()) ?? 0;
    final notes = followUp['reason'] ?? followUp['notes'] ?? '';

    // Status & CTA Logic
    final now = DateTime.now();
    final startWindow = sd.subtract(const Duration(minutes: 10));
    final endWindow = sd.add(const Duration(minutes: 60));

    final isToday =
        sd.year == now.year && sd.month == now.month && sd.day == now.day;
    final isJoinable = now.isAfter(startWindow) && now.isBefore(endWindow);

    // Badge
    String badgeText = isToday ? 'TODAY' : 'UPCOMING';
    Color badgeColor = isToday ? Colors.orange : Colors.blue;
    if (isJoinable) {
      badgeText = 'HAPPENING NOW';
      badgeColor = Colors.green;
    } else if (now.isAfter(endWindow)) {
      // Should be filtered out but just in case
      badgeText = 'COMPLETED';
      badgeColor = Colors.grey;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Container(
        decoration: BoxDecoration(
            color: _Palette.cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _Palette.primary.withValues(alpha: 0.1)),
            boxShadow: [
              BoxShadow(
                color: _Palette.primary.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              )
            ]),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: _Palette.primary.withValues(alpha: 0.05),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Row(
                children: [
                  Icon(Icons.medical_services_outlined,
                      color: _Palette.primary, size: 20),
                  const SizedBox(width: 8),
                  Text("Doctor's Follow-Up",
                      style: TextStyle(
                        color: _Palette.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      )),
                  const Spacer(),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: badgeColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      badgeText,
                      style: TextStyle(
                        color: badgeColor,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  )
                ],
              ),
            ),

            // Content
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        backgroundColor: _Palette.soft,
                        radius: 24,
                        child: Text(doctorName.isNotEmpty ? doctorName[0] : 'D',
                            style: TextStyle(
                                color: _Palette.primary,
                                fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              doctorName,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: _Palette.text,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(Icons.access_time_filled,
                                    size: 14, color: _Palette.subtext),
                                const SizedBox(width: 4),
                                Text(
                                  '${sd.day}/${sd.month}/${sd.year} • ${sd.hour > 12 ? sd.hour - 12 : sd.hour}:${sd.minute.toString().padLeft(2, '0')} ${sd.hour >= 12 ? 'PM' : 'AM'}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: _Palette.subtext,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (notes.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        notes,
                        style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade700,
                            fontStyle: FontStyle.italic),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isJoinable
                          ? () => _joinSession(doctorId, doctorName)
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isJoinable
                            ? _Palette.primary
                            : Colors.grey.shade300,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                        elevation: isJoinable ? 2 : 0,
                      ),
                      child: Text(
                        isJoinable
                            ? "Join Consultation"
                            : (now.isBefore(startWindow)
                                ? "Available at expected time"
                                : "Session Expired"),
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 15),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Container(
        decoration: BoxDecoration(
          color: _Palette.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _Palette.primary.withValues(alpha: 0.1)),
          boxShadow: [
            BoxShadow(
              color: _Palette.primary.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: _Palette.primary.withValues(alpha: 0.05),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Row(
                children: [
                  Icon(Icons.medical_services_outlined,
                      color: _Palette.primary, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    "Doctor's Follow-Up",
                    style: TextStyle(
                      color: _Palette.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(Icons.calendar_today_outlined,
                      size: 48, color: _Palette.subtext.withValues(alpha: 0.5)),
                  const SizedBox(height: 12),
                  const Text(
                    "No follow-ups scheduled",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: _Palette.text,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    "Book a consultation with our experts to start your wellness journey.",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _Palette.subtext, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () {
                        if (mounted) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const DoctorProfilesPage()),
                          );
                        }
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _Palette.primary,
                        side: const BorderSide(color: _Palette.primary),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                      child: const Text("Find a Doctor"),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Palette {
  static const primary = Color(0xFF8B5FBF);
  static const bg = Color(0xFFFDFBFF);
  static const cardBg = Color(0xFFFFFFFF);
  static const text = Color(0xFF1A1B41);
  static const subtext = Color(0xFF6B6B8E);
  static const soft = Color(0xFFF0EBFF);
}
