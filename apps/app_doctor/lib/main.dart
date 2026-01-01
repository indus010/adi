import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'services/doctor_api_service.dart';

// Doctor pages
import 'pages/doctor/new_followup_page.dart';
import 'pages/doctor/today_schedule_page.dart';
import 'pages/doctor/add_note_page.dart';
import 'pages/doctor/consult_actions_page.dart';
import 'pages/doctor/prescription_history_page.dart';
import 'pages/doctor/clinical_notes_page.dart';
import 'pages/doctor/create_prescription_page.dart';
import 'pages/doctor/video_call_page.dart';
import 'pages/doctor/doctor_availability_page.dart';
import 'pages/doctor/doctor_reports_page.dart'; // Added import for doctor reports page
// Note: doctor_status_page.dart intentionally not imported; include when used.

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const WellbeingDoctorApp());
}

/// Global profile state - allows dashboard and other pages to sync doctor name
class ProfileState {
  static String doctorName = 'Dr. Anonymous';
  // default languages shown when server doesn't provide any
  static String languages = 'Telugu, Hindi, English';
}

class WellbeingDoctorApp extends StatelessWidget {
  final DoctorApiService? initialApiService;

  const WellbeingDoctorApp({super.key, this.initialApiService});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Wellbeing Doctor',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF6C63FF),
        scaffoldBackgroundColor: const Color(0xFFF5F3FF),
      ),
      home: DoctorLoginPage(initialApiService: initialApiService),
    );
  }
}

/// Simple stub edit page to allow profile editing flows during development.
/// This is intentionally minimal — it displays the incoming values and
/// returns them to the caller when Save is pressed. Replace with a full
/// implementation when available.
class EditProfilePage extends StatelessWidget {
  final String name;
  final String roleLine;
  final String email;
  final String phone;
  final String languages;
  final String registration;
  final String specialty;
  final String clinic;
  final String about;

  const EditProfilePage({
    super.key,
    required this.name,
    required this.roleLine,
    required this.email,
    required this.phone,
    required this.languages,
    required this.registration,
    required this.specialty,
    required this.clinic,
    required this.about,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Name: $name'),
            const SizedBox(height: 8),
            Text('Email: $email'),
            const SizedBox(height: 8),
            Text('Phone: $phone'),
            const SizedBox(height: 8),
            const Spacer(),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                FilledButton(
                  onPressed: () =>
                      Navigator.of(context).pop(<String, String>{}),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () =>
                      Navigator.of(context).pop(<String, String>{}),
                  child: const Text('Save'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Simple login page for doctors. On successful validation it opens the
/// existing `DoctorDashboardPage` (no dashboard changes were made).
class DoctorLoginPage extends StatefulWidget {
  final DoctorApiService? initialApiService;

  const DoctorLoginPage({super.key, this.initialApiService});

  @override
  State<DoctorLoginPage> createState() => _DoctorLoginPageState();
}

class _DoctorLoginPageState extends State<DoctorLoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscure = true;

  // Permanent test credentials (always valid in this demo app).
  // Use these to sign in every time while developing.
  static const _testEmail = 'doctor@demo.com';
  static const _testPassword = 'demo1234';

  late final DoctorApiService _apiService;

  @override
  void initState() {
    super.initState();
    _apiService = widget.initialApiService ?? DoctorApiService();
    _checkExistingAuth();
  }

  Future<void> _checkExistingAuth() async {
    // If API service has a token, navigate to dashboard
    if (_apiService.isAuthenticated) {
      // Verify token is still valid by checking backend
      final isBackendAvailable = await DoctorApiService.checkBackendHealth();
      if (isBackendAvailable && mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => DoctorDashboardPage(apiService: _apiService),
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final email = _emailCtrl.text.trim();
    final pass = _passwordCtrl.text;

    // Check backend availability first
    setState(() {});

    final isBackendAvailable = await DoctorApiService.checkBackendHealth();

    if (!isBackendAvailable) {
      // Backend not available - use demo mode for test credentials
      if (email == _testEmail && pass == _testPassword) {
        if (mounted) {
          setState(() {});
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Backend not available. Using demo mode.'),
              backgroundColor: Colors.orange,
            ),
          );
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => DoctorDashboardPage(apiService: _apiService),
            ),
          );
          return;
        }
      } else {
        if (mounted) {
          setState(() {});
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Backend not available. Please ensure the backend server is running.',
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }
    }

    try {
      // Try to authenticate with backend - backend accepts both username and email
      final response = await http
          .post(
            Uri.parse('${DoctorApiService.baseUrl}/auth/token/'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'username': email, // Backend accepts both username and email
              'password': pass,
            }),
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final accessToken = data['access'] as String?;
        final refreshToken = data['refresh'] as String?;
        final role = data['role'] as String?;

        // Verify this is a doctor account
        if (role != 'doctor') {
          if (mounted) {
            setState(() {});
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'This account is not a doctor account. Please use doctor credentials.',
                ),
                backgroundColor: Colors.orange,
              ),
            );
          }
          return;
        }

        if (accessToken != null) {
          // Save tokens to persistent storage
          await _apiService.setAccessToken(
            accessToken,
            refreshToken: refreshToken,
          );
          // Fetch and cache the profile immediately so UI shows latest values
          try {
            // Fetch profile and update global display name and languages so dashboard shows real name
            final Map<String, dynamic> profile = await _apiService.getProfile();
            final displayName =
                (profile['full_name'] as String?)?.trim() ??
                (profile['username'] as String?) ??
                ProfileState.doctorName;
            ProfileState.doctorName = displayName;

            // Determine languages: server may return a list or string; if absent, use default
            String langStr = ProfileState.languages;
            if (profile['languages'] is List) {
              try {
                langStr = (profile['languages'] as List).join(', ');
              } catch (_) {}
            } else if (profile['languages'] is String &&
                (profile['languages'] as String).trim().isNotEmpty) {
              langStr = profile['languages'] as String;
            }
            ProfileState.languages = langStr;
          } catch (e) {
            // non-fatal - proceed to dashboard even if profile fetch fails
            print(
              'Warning: failed to fetch profile immediately after login: $e',
            );
          }

          if (mounted) {
            setState(() {});
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Successfully connected to database!'),
                backgroundColor: Colors.green,
              ),
            );
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(
                builder: (_) => DoctorDashboardPage(apiService: _apiService),
              ),
            );
            return;
          }
        }
      } else if (response.statusCode == 401) {
        // Invalid credentials
        final errorData = jsonDecode(response.body);
        final errorMsg = errorData['detail'] ?? 'Invalid credentials';
        if (mounted) {
          setState(() {});
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Authentication failed: $errorMsg'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      // If backend auth fails, try fallback to demo credentials
      if (email == _testEmail && pass == _testPassword) {
        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => DoctorDashboardPage(apiService: _apiService),
            ),
          );
          return;
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Invalid credentials. Please check your email and password.',
            ),
          ),
        );
      }
    } catch (e) {
      // Network error - try demo mode for test credentials
      if (email == _testEmail && pass == _testPassword) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Backend connection error. Using demo mode.'),
              backgroundColor: Colors.orange,
            ),
          );
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => DoctorDashboardPage(apiService: _apiService),
            ),
          );
          return;
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Login failed: $e')));
        }
      }
    } finally {
      if (mounted) {
        setState(() {});
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Doctor Login'), centerTitle: true),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Card(
              elevation: 6,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Sign in to your account',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.email),
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Please enter email';
                          }
                          if (!v.contains('@')) return 'Enter a valid email';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _passwordCtrl,
                        obscureText: _obscure,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          prefixIcon: const Icon(Icons.lock),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscure
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                            ),
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                          ),
                        ),
                        validator: (v) {
                          if (v == null || v.isEmpty)
                            return 'Please enter password';
                          if (v.length < 4) return 'Password too short';
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),
                      ElevatedButton(
                        onPressed: _submit,
                        child: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 14),
                          child: Text('Login', style: TextStyle(fontSize: 16)),
                        ),
                      ),
                      const SizedBox(height: 8),
                      IconButton(
                        tooltip: 'Reports & Metrics',
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const DoctorReportsPage(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.analytics_outlined),
                      ),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.blue.shade200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.info_outline,
                                  size: 16,
                                  color: Colors.blue.shade700,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Need a doctor account?',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.blue.shade700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Run: python backend/create_doctor.py\nOr use: username="doctor", password="doctor123"',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.blue.shade900,
                              ),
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
        ),
      ),
    );
  }
}

/// =================== DOCTOR DASHBOARD ===================

enum DoctorStatus { online, busy, inSession }

class DoctorDashboardPage extends StatefulWidget {
  final DoctorApiService? apiService;

  const DoctorDashboardPage({super.key, this.apiService});

  @override
  State<DoctorDashboardPage> createState() => _DoctorDashboardPageState();
}

class _DoctorDashboardPageState extends State<DoctorDashboardPage> {
  String _consultTab = 'scheduled'; // 'scheduled' or 'urgent'
  DoctorStatus _status = DoctorStatus.online;

  late final DoctorApiService _apiService;
  Timer? _refreshTimer;
  bool _isBackendAvailable = true;
  Timer? _backendCheckTimer;

  // Notes from database - now using structured data
  List<Map<String, dynamic>> _notes = [];

  // Getter for backward compatibility with existing code
  List<String> get quickNotes =>
      _notes.map((n) => n['note_text'] as String).toList();

  // Dynamic data from API
  List<_ConsultItem> scheduledConsults = [];
  List<_ConsultItem> urgentConsults = [];
  List<Map<String, dynamic>> queuedCalls = []; // Incoming call requests
  // Removed pendingPrescriptions - prescriptions now go directly to history
  // Mapping from consult id -> patient id (when available from API)
  final Map<String, int> _consultPatientId = {};

  @override
  void initState() {
    super.initState();
    _apiService = widget.apiService ?? DoctorApiService();
    _checkBackendAvailability();
    _loadNotes();
    _loadAppointments();
    _loadQueuedCalls();
    _loadAllPrescriptionHistory();
    // Auto-refresh data every 5 seconds for real-time updates
    // Ensures doctor sees new appointments, calls, and notes immediately
    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (mounted) {
        _loadNotes();
        _loadAppointments();
        _loadQueuedCalls();
        _loadAllPrescriptionHistory();
      }
    });
    // Check backend availability every 10 seconds
    _backendCheckTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      if (mounted) {
        _checkBackendAvailability();
      }
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _backendCheckTimer?.cancel();
    super.dispose();
  }

  Future<void> _checkBackendAvailability() async {
    final isAvailable = await DoctorApiService.checkBackendHealth();
    if (mounted && _isBackendAvailable != isAvailable) {
      setState(() {
        _isBackendAvailable = isAvailable;
      });
    }
  }

  Future<void> _loadNotes() async {
    if (!_apiService.isAuthenticated) {
      // No token, skip API call (demo mode)
      return;
    }

    setState(() {});
    try {
      final notes = await _apiService.getNotes();
      if (mounted) {
        setState(() {
          _notes = notes;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {});
        final errorMsg = e.toString();
        if (errorMsg.contains('Session expired') ||
            errorMsg.contains('Please log in again')) {
          // Session expired - clear tokens and show message
          await _apiService.clearTokens();
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Session expired. Please log in again.'),
              duration: Duration(seconds: 3),
            ),
          );
          // Optionally redirect to login after a delay
          Future.delayed(const Duration(seconds: 2), () {
            if (mounted) {
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const DoctorLoginPage()),
                (route) => false,
              );
            }
          });
        } else {
          if (!mounted) return;
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Failed to load notes: $e')));
        }
      }
    }
  }

  Future<void> _loadAppointments() async {
    if (!_apiService.isAuthenticated) {
      // No token, skip API call (demo mode)
      scheduledConsults = [];
      urgentConsults = [];
      if (mounted) setState(() {});
      return;
    }

    setState(() {});
    try {
      // Get today's appointments
      final appointments = await _apiService.getAppointments(status: 'today');

      final scheduled = <_ConsultItem>[];
      final urgent = <_ConsultItem>[];

      for (final apt in appointments) {
        final startTimeStr = apt['start_time'] as String?;
        if (startTimeStr == null) continue;

        final startTime = DateTime.tryParse(startTimeStr);
        if (startTime == null) continue;

        final patientName =
            apt['patient_name'] as String? ??
            apt['patient_username'] as String? ??
            'Unknown Patient';

        final sessionType = apt['session_type'] as String? ?? 'one_on_one';
        final isUrgent =
            apt['risk_level'] == 'high' || apt['manual_flag'] == true;

        final timeStr = _formatTime(startTime);
        final subtitle = '$timeStr • ${_formatSessionType(sessionType)}';

        final consult = _ConsultItem(
          id: apt['id'].toString(),
          patientName: patientName,
          subtitle: subtitle,
          isUrgent: isUrgent,
        );

        // Try to extract patient id if backend provided it
        // Check multiple possible field names for patient ID
        final dynamic pid =
            apt['patient'] ??
            apt['patient_id'] ??
            apt['patientId'] ??
            apt['user']; // user field might contain the ID
        final int? patientId = pid != null
            ? int.tryParse(pid.toString())
            : null;
        if (patientId != null) {
          _consultPatientId[consult.id] = patientId;
        } else {
          // Log warning if patient ID is missing (for debugging)
          print(
            '[DoctorDashboard] Warning: No patient ID found for appointment ${consult.id}, patient: $patientName',
          );
        }

        if (isUrgent) {
          urgent.add(consult);
        } else {
          scheduled.add(consult);
        }
      }

      // Sort by time
      scheduled.sort((a, b) => a.subtitle.compareTo(b.subtitle));
      urgent.sort((a, b) => a.subtitle.compareTo(b.subtitle));

      if (mounted) {
        setState(() {
          scheduledConsults = scheduled;
          urgentConsults = urgent;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          scheduledConsults = [];
          urgentConsults = [];
        });
        // Don't show error snackbar for appointments to avoid spam
      }
    }
  }

  Future<void> _loadQueuedCalls() async {
    if (!_apiService.isAuthenticated) {
      // No token, skip API call
      queuedCalls = [];
      if (mounted) setState(() {});
      return;
    }

    try {
      final calls = await _apiService.getQueuedCalls();

      if (mounted) {
        setState(() {
          queuedCalls = calls;
        });
      }
    } catch (e) {
      // Silently fail - don't spam user with errors
      if (mounted) {
        setState(() {
          queuedCalls = [];
        });
      }
    }
  }

  // Removed _loadPrescriptions - prescriptions now go directly to history when created

  String _formatTime(DateTime dateTime) {
    final hour = dateTime.hour;
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    return '$displayHour:$minute $period';
  }

  String _formatSessionType(String type) {
    switch (type) {
      case 'one_on_one':
        return 'Video consult';
      case 'group':
        return 'Group session';
      case 'workshop':
        return 'Workshop';
      case 'webinar':
        return 'Webinar';
      default:
        return 'Consultation';
    }
  }

  String _formatDate(DateTime date) {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  // Prescription history - will be loaded dynamically when needed
  Map<String, List<PrescriptionItem>> prescriptionHistory = {};

  /// Load all prescription history for all patients
  Future<void> _loadAllPrescriptionHistory() async {
    if (!_apiService.isAuthenticated) {
      // No token, skip API call (demo mode)
      return;
    }

    try {
      // Get all prescriptions for the doctor
      final prescriptions = await _apiService.getPrescriptions();

      // Group prescriptions by patient name
      final Map<String, List<Map<String, dynamic>>> groupedByPatient = {};

      for (final presc in prescriptions) {
        final patientName =
            presc['patient_name'] as String? ??
            presc['patient_username'] as String? ??
            'Unknown Patient';
        groupedByPatient.putIfAbsent(patientName, () => []).add(presc);
      }

      // Convert to PrescriptionItem and sort by date
      final Map<String, List<PrescriptionItem>> groupedHistory = {};

      for (final entry in groupedByPatient.entries) {
        final patientName = entry.key;
        final patientPrescriptions = entry.value;

        // Sort by created_at (newest first) before converting
        patientPrescriptions.sort((a, b) {
          final dateA = a['created_at'] as String?;
          final dateB = b['created_at'] as String?;
          if (dateA != null && dateB != null) {
            final parsedA = DateTime.tryParse(dateA);
            final parsedB = DateTime.tryParse(dateB);
            if (parsedA != null && parsedB != null) {
              return parsedB.compareTo(parsedA); // Newest first
            }
          }
          return 0;
        });

        // Convert to PrescriptionItem
        final items = patientPrescriptions.map((presc) {
          final medication = presc['medication'] as String? ?? '';
          final strength = presc['strength'] as String? ?? '';
          final frequency = presc['frequency'] as String? ?? '';
          final duration = presc['duration'] as String? ?? '';
          final instructions = presc['instructions'] as String? ?? '';
          final prescriptionType =
              presc['prescription_type'] as String? ?? 'new';
          final createdAt = presc['created_at'] as String?;

          // Format prescription type for display
          String typeDisplay;
          switch (prescriptionType) {
            case 'new':
              typeDisplay = 'New Prescription';
              break;
            case 'refill':
              typeDisplay = 'Refill';
              break;
            case 'historical':
              typeDisplay = 'Historical';
              break;
            default:
              typeDisplay = 'Prescription';
          }

          final summary =
              '$medication ${strength.isNotEmpty ? strength : ''} ${frequency.isNotEmpty ? frequency : ''}'
                  .trim();
          final requestedOn = createdAt != null
              ? _formatDate(DateTime.tryParse(createdAt) ?? DateTime.now())
              : _formatDate(DateTime.now());

          return PrescriptionItem(
            id: presc['id'].toString(),
            patientName: patientName,
            summary: summary.isNotEmpty ? summary : 'Prescription',
            medication: medication,
            strength: strength,
            frequency: frequency,
            duration: duration.isNotEmpty ? duration : '—',
            type: typeDisplay,
            instructions: instructions,
            requestedOn: requestedOn,
          );
        }).toList();

        groupedHistory[patientName] = items;
      }

      if (mounted) {
        setState(() {
          prescriptionHistory = groupedHistory;
        });
      }
    } catch (e) {
      // Silently fail - don't show error for prescription history loading
      // It's not critical if this fails
      if (mounted) {
        setState(() {
          // Keep existing history if loading fails
        });
      }
    }
  }

  Future<void> _loadPrescriptionHistory(
    String patientName,
    int? patientId,
  ) async {
    if (!_apiService.isAuthenticated || patientId == null) {
      prescriptionHistory[patientName] = [];
      if (mounted) setState(() {});
      return;
    }

    try {
      final history = await _apiService.getPrescriptionHistory(patientId);
      final items = history.map((presc) {
        final medication = presc['medication'] as String? ?? '';
        final strength = presc['strength'] as String? ?? '';
        final frequency = presc['frequency'] as String? ?? '';
        final duration = presc['duration'] as String? ?? '';
        final instructions = presc['instructions'] as String? ?? '';
        final prescriptionType = presc['prescription_type'] as String? ?? 'new';
        final createdAt = presc['created_at'] as String?;

        // Format prescription type for display
        String typeDisplay;
        switch (prescriptionType) {
          case 'new':
            typeDisplay = 'New Prescription';
            break;
          case 'refill':
            typeDisplay = 'Refill';
            break;
          case 'historical':
            typeDisplay = 'Historical';
            break;
          default:
            typeDisplay = 'Prescription';
        }

        final summary =
            '$medication ${strength.isNotEmpty ? strength : ''} ${frequency.isNotEmpty ? frequency : ''}'
                .trim();
        final requestedOn = createdAt != null
            ? _formatDate(DateTime.tryParse(createdAt) ?? DateTime.now())
            : _formatDate(DateTime.now());

        return PrescriptionItem(
          id: presc['id'].toString(),
          patientName: patientName,
          summary: summary.isNotEmpty ? summary : 'Prescription',
          medication: medication,
          strength: strength,
          frequency: frequency,
          duration: duration.isNotEmpty ? duration : '—',
          type: typeDisplay,
          instructions: instructions,
          requestedOn: requestedOn,
        );
      }).toList();

      if (mounted) {
        setState(() {
          prescriptionHistory[patientName] = items;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          prescriptionHistory[patientName] = [];
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        toolbarHeight: 72,
        titleSpacing: 16,
        title: const Text(
          'Doctor Dashboard',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'Reports & Metrics',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const DoctorReportsPage()),
              );
            },
            icon: const Icon(Icons.analytics_outlined),
          ),
          const SizedBox(width: 4),
          // Connection status indicator
          if (_apiService.isAuthenticated)
            Tooltip(
              message: 'Connected to database',
              child: Icon(Icons.cloud_done, color: Colors.green, size: 20),
            )
          else
            Tooltip(
              message: 'Demo mode - not connected to database',
              child: Icon(Icons.cloud_off, color: Colors.orange, size: 20),
            ),
          const SizedBox(width: 4),
          // Logout button
          if (_apiService.isAuthenticated)
            IconButton(
              tooltip: 'Logout',
              onPressed: () async {
                final navigator = Navigator.of(context);
                await _apiService.clearTokens();
                if (!mounted) return;
                navigator.pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const DoctorLoginPage()),
                  (route) => false,
                );
              },
              icon: const Icon(Icons.logout),
            ),
          const SizedBox(width: 4),
          // -------- TOP-RIGHT PROFILE SECTION ----------
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const DoctorProfilePage()),
                ).then((_) => setState(() {}));
              },
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: colorScheme.primary.withAlpha(38),
                    child: const Icon(Icons.person, size: 20),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    ProfileState.doctorName,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Icon(Icons.keyboard_arrow_down_rounded),
                ],
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                16,
                0,
                16,
                _isBackendAvailable ? 24 : 60,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildDoctorHeader(colorScheme),
                  const SizedBox(height: 16),
                  _buildQuickActionsRow(colorScheme),
                  const SizedBox(height: 20),
                  _buildConsultQueueCard(colorScheme),
                  const SizedBox(height: 20),
                  _buildAvailabilityCard(colorScheme),
                  const SizedBox(height: 20),
                  _buildPrescriptionsCard(colorScheme),
                ],
              ),
            ),
            // Persistent banner at bottom when backend is not available
            if (!_isBackendAvailable)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  color: Colors.orange,
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Backend not available. Using demo mode.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// =============== HEADER (gradient card with STATUS BADGE) ===============

  Widget _buildDoctorHeader(ColorScheme colorScheme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFF6C63FF), Color(0xFFB347FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(20),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withAlpha(36),
            ),
            child: const Icon(
              Icons.medical_information,
              color: Colors.white,
              size: 32,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ProfileState.doctorName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Clinical review & care',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 8),
                // compact status dropdown (small popup menu)
                Builder(
                  builder: (context) {
                    final statusData = _statusDisplayData(_status);
                    return PopupMenuButton<String>(
                      onSelected: (res) async {
                        // Update local status immediately for UI responsiveness
                        setState(() {
                          if (res == 'online') {
                            _status = DoctorStatus.online;
                          } else if (res == 'busy') {
                            _status = DoctorStatus.busy;
                          } else if (res == 'inSession') {
                            _status = DoctorStatus.inSession;
                          }
                        });

                        // Capture messenger before async call to safely show errors later
                        final messenger = ScaffoldMessenger.of(context);

                        // Send status update to backend
                        try {
                          if (res == 'online') {
                            // Set is_available = true for online status
                            await _apiService.updateProfile(isAvailable: true);
                          } else if (res == 'busy') {
                            // Set is_available = false for busy status
                            await _apiService.updateProfile(isAvailable: false);
                          } else if (res == 'inSession') {
                            // In session is determined by active sessions, but we can set is_available = false
                            // The backend will override this if there's an active session
                            await _apiService.updateProfile(isAvailable: false);
                          }
                        } catch (e) {
                          // If update fails, revert to previous status
                          if (!mounted) return;
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text('Failed to update status: $e'),
                              backgroundColor: Colors.red,
                            ),
                          );
                          // Revert status on error
                          setState(() {
                            // Keep current status or revert based on previous state
                          });
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'online', child: Text('Online')),
                        PopupMenuItem(value: 'busy', child: Text('Busy')),
                        PopupMenuItem(
                          value: 'inSession',
                          child: Text('In Session'),
                        ),
                      ],
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: statusData.color.withAlpha(31),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              statusData.icon,
                              size: 14,
                              color: statusData.color,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              statusData.label,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: statusData.color,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              Icons.arrow_drop_down,
                              size: 18,
                              color: statusData.color,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.verified_user, color: Colors.white),
        ],
      ),
    );
  }

  _StatusDisplayData _statusDisplayData(DoctorStatus status) {
    switch (status) {
      case DoctorStatus.online:
        return _StatusDisplayData(
          label: 'Online',
          color: const Color(0xFF4CAF50),
          icon: Icons.circle,
        );
      case DoctorStatus.busy:
        return _StatusDisplayData(
          label: 'Busy',
          color: const Color(0xFFFFA000),
          icon: Icons.schedule,
        );
      case DoctorStatus.inSession:
        return _StatusDisplayData(
          label: 'In session',
          color: const Color(0xFFE53935),
          icon: Icons.meeting_room,
        );
    }
  }

  /// =============== QUICK ACTION ROW ===============

  Widget _buildQuickActionsRow(ColorScheme cs) {
    return Row(
      children: [
        Expanded(
          child: _quickActionPill(
            label: "Today's schedule",
            icon: Icons.event_note_outlined,
            background: const Color(0xFFEDEBFF),
            borderColor: cs.primary.withAlpha(102),
            textColor: const Color(0xFF4C458C),
            onTap: _openTodayScheduleSheet,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _quickActionPill(
            label: 'New follow-up',
            icon: Icons.add_circle_outline,
            background: const Color(0xFFEDEBFF),
            borderColor: cs.primary.withAlpha(102),
            textColor: const Color(0xFF4C458C),
            onTap: _openNewFollowUpSheet,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _quickActionPill(
            label: 'Add note',
            icon: Icons.note_add_outlined,
            background: const Color(0xFF4C458C),
            borderColor: const Color(0xFF4C458C),
            textColor: Colors.white,
            filled: true,
            onTap: _openAddNoteSheet,
          ),
        ),
      ],
    );
  }

  Widget _quickActionPill({
    required String label,
    required IconData icon,
    required Color background,
    required Color borderColor,
    required Color textColor,
    required VoidCallback onTap,
    bool filled = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: borderColor, width: 1),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: textColor),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: filled ? FontWeight.w700 : FontWeight.w600,
                  color: textColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---- Quick Action Behaviours ----

  void _openTodayScheduleSheet() {
    final allToday = [...scheduledConsults, ...urgentConsults];

    final mapped = allToday
        .map(
          (c) => {
            'id': c.id,
            'patientName': c.patientName,
            'subtitle': c.subtitle,
            'isUrgent': c.isUrgent,
          },
        )
        .toList();

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => TodaySchedulePage(consults: mapped)),
    );
  }

  void _openNewFollowUpSheet() {
    final consultsList = [...scheduledConsults, ...urgentConsults]
        .map(
          (c) => {
            'id': c.id,
            'patient_name': c.patientName,
            'patient_id': _consultPatientId[c.id],
          },
        )
        .toList();

    Navigator.push<Map<String, dynamic>?>(
      context,
      MaterialPageRoute(
        builder: (_) => NewFollowUpPage(consults: consultsList),
      ),
    ).then((result) {
      if (result != null && mounted) {
        final name = result['name'] ?? '';
        final date = result['date'] as DateTime?;

        // If patient id is available, create follow-up on the backend.
        final dynamic pidRaw = result['patient_id'];
        final int? patientId = pidRaw is int
            ? pidRaw
            : (pidRaw != null ? int.tryParse('$pidRaw') : null);

        if (patientId != null) {
          // create follow-up via API and refresh appointments
          () async {
            try {
              await _apiService.createFollowUp(
                patientId: patientId,
                scheduledDate: (date ?? DateTime.now())
                    .toUtc()
                    .toIso8601String(),
                reason: result['reason'] ?? result['notes'] ?? '',
              );
              // Refresh appointment list so UI shows updates
              await _loadAppointments();
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Follow-up created for $name on ${date != null ? '${date.day}/${date.month}/${date.year}' : 'unknown date'}',
                  ),
                ),
              );
            } catch (e) {
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Failed to create follow-up: $e')),
              );
            }
          }();
        } else {
          // No patient id available (manual entry) — just show confirmation to doctor
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Follow-up recorded locally for $name on ${date != null ? '${date.day}/${date.month}/${date.year}' : 'unknown date'}',
              ),
            ),
          );
        }
      }
    });
  }

  void _openAddNoteSheet() async {
    final result = await Navigator.push<Map<String, dynamic>?>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            AddNotePage(existingNotes: _notes, apiService: _apiService),
      ),
    );

    if (result != null) {
      // If note was saved via API (result contains 'saved'), reload notes from backend
      if (result.containsKey('saved') && result['saved'] == true) {
        await _loadNotes();
        if (!mounted) return;
        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Note saved and loaded from database'),
            backgroundColor: Colors.green,
          ),
        );
      } else if (result.containsKey('note')) {
        // Note was saved in demo mode (local only)
        // Add to local notes list so it shows up in the UI
        final noteText = result['note'] as String?;
        final isPinned = result['isPinned'] as bool? ?? false;

        if (noteText != null && noteText.isNotEmpty) {
          setState(() {
            _notes.add({
              'id': DateTime.now()
                  .millisecondsSinceEpoch, // Temporary ID for demo
              'note_text': noteText,
              'is_pinned': isPinned,
              'created_at': DateTime.now().toIso8601String(),
              'updated_at': DateTime.now().toIso8601String(),
            });
          });
          if (!mounted) return;

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Note saved locally (demo mode - will not persist after app restart)',
              ),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 3),
            ),
          );
        }
      }
    }
  }

  // Small stats removed — now shown in Reports & Metrics page to avoid duplication.

  /// =============== CONSULT QUEUE ===============

  Widget _buildConsultQueueCard(ColorScheme colorScheme) {
    final list = _consultTab == 'scheduled'
        ? scheduledConsults
        : urgentConsults;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(10),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Consult queue',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          const Text(
            'Scheduled consults & urgent requests from counsellors',
            style: TextStyle(fontSize: 12, color: Colors.black54),
          ),
          const SizedBox(height: 12),
          _buildConsultTabs(colorScheme),
          const SizedBox(height: 8),
          if (list.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'No consults in this list.',
                style: TextStyle(fontSize: 13),
              ),
            )
          else
            ...list.map((c) => _buildConsultTile(c)).toList(),
        ],
      ),
    );
  }

  Widget _buildConsultTabs(ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F0FF),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          _consultTabChip(
            label: 'Scheduled',
            value: 'scheduled',
            colorScheme: colorScheme,
          ),
          _consultTabChip(
            label: 'Urgent',
            value: 'urgent',
            colorScheme: colorScheme,
          ),
        ],
      ),
    );
  }

  Widget _consultTabChip({
    required String label,
    required String value,
    required ColorScheme colorScheme,
  }) {
    final bool selected = _consultTab == value;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _consultTab = value;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: Colors.black.withAlpha(13),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: selected ? colorScheme.primary : Colors.black54,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ====== AUDIO & VIDEO CALL BUTTONS INSIDE EACH CONSULT TILE ======

  Widget _buildConsultTile(_ConsultItem c) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 4),
      color: const Color(0xFFF9F7FF),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        leading: CircleAvatar(
          backgroundColor: c.isUrgent
              ? Colors.redAccent.withAlpha(36)
              : Colors.white,
          child: Icon(
            c.isUrgent ? Icons.warning_amber_rounded : Icons.person_outline,
            color: c.isUrgent ? Colors.redAccent : Colors.black87,
          ),
        ),
        title: Text(
          c.patientName,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(c.subtitle, style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 6),
            _callButton(
              icon: c.callType == 'video'
                  ? Icons.videocam_rounded
                  : Icons.phone,
              label: c.callType == 'video' ? 'Video Call' : 'Voice Call',
              color: c.callType == 'video' ? Colors.teal : Colors.green,
              onPressed: () => _startVideoCall(c),
            ),
          ],
        ),
        trailing: IconButton(
          icon: const Icon(Icons.more_horiz),
          onPressed: () async {
            final action = await Navigator.push<String?>(
              context,
              MaterialPageRoute(
                builder: (_) => ConsultActionsPage(
                  consult: {
                    'id': c.id,
                    'patientName': c.patientName,
                    'subtitle': c.subtitle,
                    'isUrgent': c.isUrgent,
                  },
                ),
              ),
            );

            if (!mounted) return;

            if (action == 'history') {
              // View medical history - show prescription history
              final patientId = _consultPatientId[c.id];
              if (patientId != null) {
                // Load prescription history if not already loaded
                if (!prescriptionHistory.containsKey(c.patientName) ||
                    prescriptionHistory[c.patientName]!.isEmpty) {
                  await _loadPrescriptionHistory(c.patientName, patientId);
                }

                final history = prescriptionHistory[c.patientName] ?? [];
                final mapped = history
                    .map(
                      (h) => {
                        'id': h.id,
                        'summary': h.summary,
                        'medication': h.medication,
                        'strength': h.strength,
                        'frequency': h.frequency,
                        'duration': h.duration,
                        'instructions': h.instructions,
                        'requestedOn': h.requestedOn,
                        'type': h.type,
                      },
                    )
                    .toList();

                if (mounted) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PrescriptionHistoryPage(
                        patient: c.patientName,
                        history: mapped,
                      ),
                    ),
                  );
                }
              } else {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Unable to load prescription history. Patient ID not found.',
                      ),
                      backgroundColor: Colors.orange,
                    ),
                  );
                }
              }
            } else if (action == 'notes') {
              // Add clinical notes - open clinical notes page
              final patientId = _consultPatientId[c.id];
              final consultId = int.tryParse(c.id);

              if (mounted) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ClinicalNotesPage(
                      patientName: c.patientName,
                      patientId: patientId,
                      consultId: consultId,
                      apiService: _apiService,
                    ),
                  ),
                );
              }
            } else if (action == 'end') {
              // End consult: remove from both queues and add a placeholder to prescribe list
              setState(() {
                scheduledConsults.removeWhere((item) => item.id == c.id);
                urgentConsults.removeWhere((item) => item.id == c.id);

                final requestedOn = _formatDate(DateTime.now());
                final newRx = PrescriptionItem(
                  id: 'local_${DateTime.now().millisecondsSinceEpoch}',
                  patientName: c.patientName,
                  summary: 'Prescribe medication after consult',
                  medication: '',
                  strength: '',
                  frequency: '',
                  duration: '—',
                  type: 'Post-consult',
                  instructions: '',
                  requestedOn: requestedOn,
                );

                // Add directly to prescription history (no pending/sign step)
                prescriptionHistory
                    .putIfAbsent(c.patientName, () => [])
                    .insert(0, newRx);
              });

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Consult ended — moved ${c.patientName} to Prescribe medication',
                  ),
                ),
              );

              // Mark appointment as completed in backend when possible
              final int? aptId = int.tryParse(c.id);
              if (_apiService.isAuthenticated && aptId != null) {
                try {
                  await _apiService.updateAppointment(
                    appointmentId: aptId,
                    status: 'completed',
                  );
                } catch (e) {
                  // Log and continue; local state already updated
                  debugPrint('Failed to mark appointment completed: $e');
                }
              }

              if (!mounted) return;

              // Open create prescription page immediately so doctor can prescribe
              final result = await Navigator.push<Map<String, dynamic>?>(
                context,
                MaterialPageRoute(
                  builder: (_) => CreatePrescriptionPage(
                    patientName: c.patientName,
                    consultId: c.id,
                    patientId: _consultPatientId[c.id],
                    consults: [...scheduledConsults, ...urgentConsults]
                        .map((x) => {'id': x.id, 'patientName': x.patientName})
                        .toList(),
                    consultPatientMap: _consultPatientId,
                  ),
                ),
              );

              if (!mounted) return;
              if (result != null) {
                final consultId = result['consult_id'] as String? ?? '';
                final patientName =
                    result['patient_name'] as String? ?? c.patientName;

                // Handle both old format (single medication) and new format (list of medications)
                final dynamic medicationsData = result['medications'];
                List<Map<String, String>> medications;

                if (medicationsData != null && medicationsData is List) {
                  // New format: list of medications
                  medications = List<Map<String, String>>.from(
                    medicationsData.map((m) => Map<String, String>.from(m)),
                  );
                } else {
                  // Old format: single medication (for backward compatibility)
                  medications = [
                    {
                      'medication': result['medication'] as String? ?? '',
                      'strength': result['strength'] as String? ?? '',
                      'frequency': result['frequency'] as String? ?? '',
                      'duration': result['duration'] as String? ?? '',
                      'instructions': result['instructions'] as String? ?? '',
                    },
                  ];
                }

                int? patientId;
                final dynamic returnedPid = result['patient_id'];
                if (returnedPid != null) {
                  patientId = int.tryParse(returnedPid.toString());
                }
                if (patientId == null && consultId.isNotEmpty) {
                  patientId = _consultPatientId[consultId];
                }
                if (patientId == null) {
                  final all = [...scheduledConsults, ...urgentConsults];
                  final match = all.firstWhere(
                    (x) => x.patientName == patientName,
                    orElse: () =>
                        _ConsultItem(id: '', patientName: '', subtitle: ''),
                  );
                  if (match.id.isNotEmpty)
                    patientId = _consultPatientId[match.id];
                }

                // Prescriptions must be saved to database - no local fallback
                if (!_apiService.isAuthenticated) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'You must be logged in to create prescriptions',
                        ),
                      ),
                    );
                  }
                  return;
                }

                if (patientId == null) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Patient ID is required to create a prescription',
                        ),
                      ),
                    );
                  }
                  return;
                }

                // Create a prescription for each medication
                int successCount = 0;
                int failCount = 0;

                for (final med in medications) {
                  if ((med['medication'] ?? '').trim().isEmpty) continue;

                  try {
                    final created = await _apiService.createPrescription(
                      patientId: patientId,
                      medication: med['medication'] ?? '',
                      strength: med['strength'],
                      frequency: med['frequency'],
                      duration: med['duration'],
                      instructions: med['instructions'],
                      sessionId: consultId.isNotEmpty
                          ? int.tryParse(consultId)
                          : null,
                    );

                    final summary =
                        '${created['medication'] ?? ''} ${created['strength'] ?? ''} ${created['frequency'] ?? ''}'
                            .trim();
                    final requestedOn = created['created_at'] != null
                        ? _formatDate(
                            DateTime.tryParse(created['created_at']) ??
                                DateTime.now(),
                          )
                        : _formatDate(DateTime.now());

                    final newRx = PrescriptionItem(
                      id: created['id'].toString(),
                      patientName: patientName,
                      summary: summary.isNotEmpty ? summary : 'Prescription',
                      medication:
                          created['medication'] ?? med['medication'] ?? '',
                      strength: created['strength'] ?? med['strength'] ?? '',
                      frequency: created['frequency'] ?? med['frequency'] ?? '',
                      duration: created['duration'] ?? med['duration'] ?? '',
                      type:
                          (created['prescription_type'] as String?) ??
                          'New prescription',
                      instructions:
                          created['instructions'] ?? med['instructions'] ?? '',
                      requestedOn: requestedOn,
                    );

                    setState(() {
                      // Add directly to prescription history (no pending/sign step)
                      prescriptionHistory
                          .putIfAbsent(patientName, () => [])
                          .insert(0, newRx);
                    });

                    successCount++;
                  } catch (e) {
                    failCount++;
                    print(
                      '[DoctorDashboard] Failed to create prescription for ${med['medication']}: $e',
                    );
                  }
                }

                if (mounted) {
                  if (successCount > 0 && failCount == 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          successCount == 1
                              ? 'Prescription saved to database for $patientName'
                              : '$successCount prescriptions saved to database for $patientName',
                        ),
                      ),
                    );
                  } else if (successCount > 0 && failCount > 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          '$successCount prescription(s) saved, $failCount failed',
                        ),
                        backgroundColor: Colors.orange,
                      ),
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Failed to save prescriptions to database',
                        ),
                        backgroundColor: Colors.red,
                        duration: const Duration(seconds: 5),
                      ),
                    );
                  }
                }
              }
            } else if (action != null && mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Action "${action}" selected for ${c.patientName}',
                  ),
                ),
              );
            }
          },
        ),
      ),
    );
  }

  Widget _callButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          side: BorderSide(color: color.withAlpha(153)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        icon: Icon(icon, size: 18, color: color),
        label: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ),
    );
  }

  void _startVideoCall(_ConsultItem consult) async {
    // Debug: Print all queued calls with full details
    print('[Doctor] Looking for call from patient: ${consult.patientName}');

    // Get patient ID if available
    final int? targetPatientId = _consultPatientId[consult.id];
    print('[Doctor] Target Patient ID: ${targetPatientId ?? "Unknown"}');

    print('[Doctor] Total queued calls: ${queuedCalls.length}');
    for (var call in queuedCalls) {
      print('[Doctor] Call Details: $call');
    }

    // Find the active call for this patient
    // Priority 1: Match by User ID
    // Priority 2: Match by exact Username
    // Priority 3: Fuzzy match (if part of name is in username)

    final patientCall = queuedCalls.firstWhere((call) {
      // 1. Try ID matching
      if (targetPatientId != null) {
        final dynamic callUserId =
            call['user'] ?? call['user_id'] ?? call['patient'];
        if (callUserId != null) {
          final int? cId = int.tryParse(callUserId.toString());
          if (cId == targetPatientId) {
            print('[Doctor] MATCH FOUND by ID: $cId');
            return true;
          }
        }
      }

      // Try Session ID matching (CRITICAL for scheduled sessions)
      final int? callSessionId = call['session'];
      if (callSessionId != null) {
        // consult.id should be the session ID string
        if (consult.id == callSessionId.toString()) {
          print('[Doctor] MATCH FOUND by Session ID: $callSessionId');
          return true;
        }
      }

      // 2. Try Name matching
      final userName =
          (call['user_username'] as String?) ??
          (call['user_name'] as String?) ??
          (call['username'] as String?) ??
          '';

      final patientNameLower = consult.patientName.toLowerCase().trim();
      final userNameLower = userName.toLowerCase().trim();

      // Exact or container match
      if (userNameLower == patientNameLower ||
          userNameLower.contains(patientNameLower) ||
          patientNameLower.contains(userNameLower)) {
        print('[Doctor] MATCH FOUND by Direct String Match');
        return true;
      }

      // Fuzzy token match (e.g. "sridhar" in "gudasridharreddy2002")
      final patientTokens = patientNameLower
          .split(' ')
          .where((t) => t.length > 3)
          .toList();
      for (final token in patientTokens) {
        if (userNameLower.contains(token)) {
          print(
            '[Doctor] MATCH FOUND by Fuzzy Token Match: "$token" in "$userNameLower"',
          );
          return true;
        }
      }

      return false;
    }, orElse: () => <String, dynamic>{});

    if (patientCall.isEmpty) {
      // No active call found - patient hasn't called yet
      print('[Doctor] No matching call found for ${consult.patientName}');

      // Construct debug info about successful fetches
      String debugInfo = queuedCalls
          .map(
            (c) =>
                "${c['user_username'] ?? c['user_name'] ?? 'Unknown'} (ID: ${c['id']})",
          )
          .join(', ');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${consult.patientName} hasn\'t started a call yet.'),
              Text(
                'Available calls: ${debugInfo.isEmpty ? "None" : debugInfo}',
                style: const TextStyle(fontSize: 10, color: Colors.white70),
              ),
            ],
          ),
          backgroundColor: Colors.orange,
          duration: const Duration(seconds: 5),
        ),
      );
      return;
    }

    print('[Doctor] Found matching call: ${patientCall['id']}');

    final callId = patientCall['id'] as int;
    final callType = patientCall['call_type'] as String? ?? 'video';
    final isVideoCall = callType == 'video';

    // Show feedback
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Joining ${isVideoCall ? "video" : "voice"} call with ${consult.patientName}...',
        ),
      ),
    );

    try {
      // Accept the call
      await _apiService.acceptCall(callId);

      if (!mounted) return;

      // Navigate to video call page
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => VideoCallPage(
            callId: callId,
            patientName: consult.patientName,
            isVideoCall: isVideoCall,
            accessToken: _apiService.accessToken,
          ),
        ),
      );

      // Refresh queued calls after returning
      _loadQueuedCalls();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to join call: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  /// =============== AVAILABILITY CALENDAR ===============

  Widget _buildAvailabilityCard(ColorScheme colorScheme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(10),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'My Availability',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              TextButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          DoctorAvailabilityPage(apiService: _apiService),
                    ),
                  ).then((_) {
                    // Refresh availability if needed
                  });
                },
                icon: const Icon(Icons.calendar_today, size: 18),
                label: const Text('Manage'),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF8B5FBF),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Set your consultation hours and session costs',
            style: TextStyle(fontSize: 12, color: Colors.black54),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      DoctorAvailabilityPage(apiService: _apiService),
                ),
              );
            },
            icon: const Icon(Icons.schedule),
            label: const Text('Set Availability & Pricing'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF8B5FBF),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  /// =============== PRESCRIPTIONS ===============

  Widget _buildPrescriptionsCard(ColorScheme colorScheme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(10),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Prescribe medication',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
              FilledButton.tonal(
                onPressed: () async {
                  // Open create prescription page (doctor chooses patient/consult)
                  final result = await Navigator.push<Map<String, dynamic>?>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CreatePrescriptionPage(
                        patientName: '',
                        consultId: '',
                        consults: [...scheduledConsults, ...urgentConsults]
                            .map(
                              (c) => {'id': c.id, 'patientName': c.patientName},
                            )
                            .toList(),
                        consultPatientMap: _consultPatientId,
                      ),
                    ),
                  );

                  if (result == null || !mounted) return;

                  final consultId = result['consult_id'] as String? ?? '';
                  final patientName =
                      result['patient_name'] as String? ?? 'Unknown Patient';

                  // Handle both old format (single medication) and new format (list of medications)
                  final dynamic medicationsData = result['medications'];
                  List<Map<String, String>> medications;

                  if (medicationsData != null && medicationsData is List) {
                    // New format: list of medications
                    medications = List<Map<String, String>>.from(
                      medicationsData.map((m) => Map<String, String>.from(m)),
                    );
                  } else {
                    // Old format: single medication (for backward compatibility)
                    medications = [
                      {
                        'medication': result['medication'] as String? ?? '',
                        'strength': result['strength'] as String? ?? '',
                        'frequency': result['frequency'] as String? ?? '',
                        'duration': result['duration'] as String? ?? '',
                        'instructions': result['instructions'] as String? ?? '',
                      },
                    ];
                  }

                  // Try to persist via API if we have patient id and are authenticated
                  int? patientId;
                  // Prefer explicit patient_id returned from the create page
                  final dynamic returnedPid = result['patient_id'];
                  if (returnedPid != null) {
                    patientId = int.tryParse(returnedPid.toString());
                  }
                  if (patientId == null && consultId.isNotEmpty) {
                    patientId = _consultPatientId[consultId];
                  }
                  if (patientId == null) {
                    // Try to find by matching name in consult lists
                    final all = [...scheduledConsults, ...urgentConsults];
                    final match = all.firstWhere(
                      (c) => c.patientName == patientName,
                      orElse: () =>
                          _ConsultItem(id: '', patientName: '', subtitle: ''),
                    );
                    if (match.id.isNotEmpty)
                      patientId = _consultPatientId[match.id];
                  }

                  // Prescriptions must be saved to database - no local fallback
                  if (!_apiService.isAuthenticated) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'You must be logged in to create prescriptions',
                          ),
                        ),
                      );
                    }
                    return;
                  }

                  if (patientId == null) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Patient ID is required to create a prescription',
                          ),
                        ),
                      );
                    }
                    return;
                  }

                  // Create a prescription for each medication
                  int successCount = 0;
                  int failCount = 0;

                  for (final med in medications) {
                    if ((med['medication'] ?? '').trim().isEmpty) continue;

                    try {
                      final created = await _apiService.createPrescription(
                        patientId: patientId,
                        medication: med['medication'] ?? '',
                        strength: med['strength'],
                        frequency: med['frequency'],
                        duration: med['duration'],
                        instructions: med['instructions'],
                        sessionId: consultId.isNotEmpty
                            ? int.tryParse(consultId)
                            : null,
                      );

                      final summary =
                          '${created['medication'] ?? ''} ${created['strength'] ?? ''} ${created['frequency'] ?? ''}'
                              .trim();
                      final requestedOn = created['created_at'] != null
                          ? _formatDate(
                              DateTime.tryParse(created['created_at']) ??
                                  DateTime.now(),
                            )
                          : _formatDate(DateTime.now());

                      final newRx = PrescriptionItem(
                        id: created['id'].toString(),
                        patientName: patientName,
                        summary: summary.isNotEmpty ? summary : 'Prescription',
                        medication:
                            created['medication'] ?? med['medication'] ?? '',
                        strength: created['strength'] ?? med['strength'] ?? '',
                        frequency:
                            created['frequency'] ?? med['frequency'] ?? '',
                        duration: created['duration'] ?? med['duration'] ?? '',
                        type:
                            (created['prescription_type'] as String?) ??
                            'New prescription',
                        instructions:
                            created['instructions'] ??
                            med['instructions'] ??
                            '',
                        requestedOn: requestedOn,
                      );

                      setState(() {
                        // Add directly to prescription history (no pending/sign step)
                        prescriptionHistory
                            .putIfAbsent(patientName, () => [])
                            .insert(0, newRx);
                      });

                      successCount++;
                    } catch (e) {
                      failCount++;
                      print(
                        '[DoctorDashboard] Failed to create prescription for ${med['medication']}: $e',
                      );
                    }
                  }

                  if (mounted) {
                    if (successCount > 0 && failCount == 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            successCount == 1
                                ? 'Prescription saved to database for $patientName'
                                : '$successCount prescriptions saved to database for $patientName',
                          ),
                        ),
                      );
                    } else if (successCount > 0 && failCount > 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            '$successCount prescription(s) saved, $failCount failed',
                          ),
                          backgroundColor: Colors.orange,
                        ),
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Failed to save prescriptions to database',
                          ),
                          backgroundColor: Colors.red,
                          duration: const Duration(seconds: 5),
                        ),
                      );
                    }
                  }
                },
                child: const Text('Create'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Create and manage patient prescriptions',
            style: TextStyle(fontSize: 12, color: Colors.black54),
          ),
          const SizedBox(height: 12),
          const Text(
            'Prescription history',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          const Text(
            'Previous prescriptions by patient',
            style: TextStyle(fontSize: 12, color: Colors.black54),
          ),
          const SizedBox(height: 8),
          if (prescriptionHistory.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Text(
                'No prescription history available.',
                style: TextStyle(color: Colors.grey),
              ),
            )
          else
            ...prescriptionHistory.entries.map((entry) {
              final patient = entry.key;
              final list = entry.value;
              return ListTile(
                title: Text(
                  patient,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text('${list.length} past prescription(s)'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  final mapped = list
                      .map(
                        (h) => {
                          'id': h.id,
                          'summary': h.summary,
                          'medication': h.medication,
                          'strength': h.strength,
                          'frequency': h.frequency,
                          'duration': h.duration,
                          'instructions': h.instructions,
                          'requestedOn': h.requestedOn,
                          'type': h.type,
                        },
                      )
                      .toList();
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PrescriptionHistoryPage(
                        patient: patient,
                        history: mapped,
                      ),
                    ),
                  );
                },
              );
            }),
        ],
      ),
    );
  }
}

/// =================== SIMPLE DATA MODELS ===================

class _ConsultItem {
  final String id;
  final String patientName;
  final String subtitle;
  final bool isUrgent;
  final String callType; // 'voice' or 'video'

  _ConsultItem({
    required this.id,
    required this.patientName,
    required this.subtitle,
    this.isUrgent = false,
    this.callType = 'video', // Default to video for backward compatibility
  });
}

class PrescriptionItem {
  final String id;
  final String patientName;
  final String summary;

  // New structured fields for signing screen
  final String medication;
  final String strength;
  final String frequency;
  final String duration;
  final String type;
  final String instructions;
  final String requestedOn;

  PrescriptionItem({
    required this.id,
    required this.patientName,
    required this.summary,
    required this.medication,
    required this.strength,
    required this.frequency,
    required this.duration,
    required this.type,
    required this.instructions,
    required this.requestedOn,
  });
}

class _StatusDisplayData {
  final String label;
  final Color color;
  final IconData icon;

  _StatusDisplayData({
    required this.label,
    required this.color,
    required this.icon,
  });
}

/// =================== VIEW PROFILE PAGE ===================

class DoctorProfilePage extends StatefulWidget {
  const DoctorProfilePage({super.key});

  @override
  State<DoctorProfilePage> createState() => _DoctorProfilePageState();
}

class _DoctorProfilePageState extends State<DoctorProfilePage> {
  String name = 'Dr. Anonymous';
  String roleLine = 'Psychiatry • 5+ years experience';
  String email = 'doctor@example.com';
  String phone = '+91 98765 43210';
  // prefer the requested default order for every login when server doesn't provide languages
  String languages = ProfileState.languages;
  String registration = 'APMC / 123456';
  String specialty = 'Psychiatry';
  String clinic = 'Wellbeing Telehealth Clinic';
  String about =
      'I provide online mental health consultations focusing on anxiety, '
      'depression, and stress-related conditions. I follow evidence-based '
      'guidelines and work collaboratively with counsellors for holistic care.';

  final DoctorApiService _apiService = DoctorApiService();

  @override
  void initState() {
    super.initState();
    // Always fetch latest profile from server when opening the profile page
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadProfile();
    });
  }

  Future<void> _loadProfile() async {
    try {
      // Ensure tokens from storage are loaded so this instance can authenticate requests
      await _apiService.initialize();
      final Map<String, dynamic> profile = await _apiService.getProfile();
      if (!mounted) return;
      setState(() {
        name =
            (profile['full_name'] as String?)?.trim() ??
            (profile['username'] as String?) ??
            name;
        email = (profile['email'] as String?) ?? email;
        specialty = (profile['specialization'] as String?) ?? specialty;
        registration =
            (profile['license_number'] != null &&
                (profile['license_number'] as String).isNotEmpty)
            ? 'License: ${profile['license_number']}'
            : registration;
        // languages might be list or string; if absent, keep global default
        if (profile['languages'] is List) {
          try {
            languages = (profile['languages'] as List).join(', ');
          } catch (_) {
            languages = ProfileState.languages;
          }
        } else if (profile['languages'] is String &&
            (profile['languages'] as String).trim().isNotEmpty) {
          languages = profile['languages'] as String;
        } else {
          languages = ProfileState.languages;
        }
        about = (profile['bio'] as String?) ?? about;
        // experience_years -> include in roleLine
        final exp = profile['experience_years'];
        if (exp != null && exp.toString().isNotEmpty) {
          roleLine = '$specialty • ${exp.toString()} years experience';
        } else {
          roleLine = '$specialty • 5+ years experience';
        }
        // Update global profile state so other pages (dashboard header) reflect this name
        ProfileState.doctorName = name;
      });
    } catch (e) {
      // ignore - keep existing placeholders
      print('Failed to load doctor profile: $e');
    }
  }

  Future<void> _handleLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      // Set doctor as unavailable when logging out
      try {
        await _apiService.updateProfile(isAvailable: false);
      } catch (e) {
        // Log error but continue with logout even if update fails
        print('Failed to update status on logout: $e');
      }

      _apiService.setAccessToken(null);
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const DoctorLoginPage()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Doctor profile')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: colorScheme.primary.withAlpha(38),
                child: const Icon(Icons.person, size: 32),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(roleLine, style: const TextStyle(fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            'Personal information',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: const Text('Email'),
            subtitle: Text(email),
            leading: const Icon(Icons.email_outlined),
          ),
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: const Text('Phone'),
            subtitle: Text(phone),
            leading: const Icon(Icons.phone_outlined),
          ),
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: const Text('Languages'),
            subtitle: Text(languages),
            leading: const Icon(Icons.language_outlined),
          ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 16),
          const Text(
            'Professional details',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: const Text('Medical registration number'),
            subtitle: Text(registration),
            leading: const Icon(Icons.badge_outlined),
          ),
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: const Text('Primary specialty'),
            subtitle: Text(specialty),
            leading: const Icon(Icons.local_hospital_outlined),
          ),
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: const Text('Clinic / Hospital'),
            subtitle: Text(clinic),
            leading: const Icon(Icons.location_city_outlined),
          ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 16),
          const Text('About', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(about, style: const TextStyle(fontSize: 13)),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () async {
              await Navigator.push<Map<String, String>>(
                context,
                MaterialPageRoute(
                  builder: (_) => EditProfilePage(
                    name: name,
                    roleLine: roleLine,
                    email: email,
                    phone: phone,
                    languages: languages,
                    registration: registration,
                    specialty: specialty,
                    clinic: clinic,
                    about: about,
                  ),
                ),
              );

              if (!mounted) return;
            },
            icon: const Icon(Icons.edit),
            label: const Text('Edit profile'),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _handleLogout,
            style: FilledButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }
}

/// =================== ACCOUNT SETTINGS PAGE ===================

class AccountSettingsPage extends StatefulWidget {
  const AccountSettingsPage({super.key});

  @override
  State<AccountSettingsPage> createState() => _AccountSettingsPageState();
}

class _AccountSettingsPageState extends State<AccountSettingsPage> {
  bool _emailNotifications = true;
  bool _smsNotifications = false;
  bool _inAppNotifications = true;
  bool _twoFactorEnabled = true;
  bool _showOnlineStatus = true;
  bool _dndEnabled = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Account settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Security', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(Icons.lock_outline),
            title: const Text('Change password'),
            subtitle: const Text('Update your login password'),
            onTap: () async {
              await Navigator.push<void>(
                context,
                MaterialPageRoute(builder: (_) => const ChangePasswordPage()),
              );
            },
          ),
          SwitchListTile(
            value: _twoFactorEnabled,
            onChanged: (val) {
              setState(() => _twoFactorEnabled = val);
            },
            title: const Text('Two-factor authentication'),
            subtitle: const Text(
              'Extra security using OTP / authenticator app',
            ),
            secondary: const Icon(Icons.shield_outlined),
          ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 16),
          const Text(
            'Notifications',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            value: _emailNotifications,
            onChanged: (val) {
              setState(() => _emailNotifications = val);
            },
            title: const Text('Email notifications'),
            subtitle: const Text('Appointments, prescriptions, billing'),
            secondary: const Icon(Icons.email_outlined),
          ),
          SwitchListTile(
            value: _smsNotifications,
            onChanged: (val) {
              setState(() => _smsNotifications = val);
            },
            title: const Text('SMS notifications'),
            subtitle: const Text('Urgent alerts and OTP'),
            secondary: const Icon(Icons.sms_outlined),
          ),
          SwitchListTile(
            value: _inAppNotifications,
            onChanged: (val) {
              setState(() => _inAppNotifications = val);
            },
            title: const Text('In-app notifications'),
            subtitle: const Text('Push alerts inside the app'),
            secondary: const Icon(Icons.notifications_active_outlined),
          ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 16),
          const Text(
            'Availability & privacy',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            value: _showOnlineStatus,
            onChanged: (val) {
              setState(() => _showOnlineStatus = val);
            },
            title: const Text('Show online status'),
            subtitle: const Text('Patients can see when you are online'),
            secondary: const Icon(Icons.circle_outlined),
          ),
          SwitchListTile(
            value: _dndEnabled,
            onChanged: (val) {
              setState(() => _dndEnabled = val);
            },
            title: const Text('Do Not Disturb'),
            subtitle: const Text('Pause new consult requests & alerts'),
            secondary: const Icon(Icons.do_not_disturb_on_outlined),
          ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 16),
          const Text(
            'App preferences',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(Icons.language_outlined),
            title: const Text('Language'),
            subtitle: const Text('English (default)'),
            onTap: () {},
          ),
          ListTile(
            leading: const Icon(Icons.dark_mode_outlined),
            title: const Text('Theme'),
            subtitle: const Text('Light • uses system theme'),
            onTap: () {},
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Settings saved (demo only).')),
              );
            },
            child: const Text('Save settings'),
          ),
        ],
      ),
    );
  }
}

/// =================== CHANGE PASSWORD PAGE ===================

class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _oldCtrl = TextEditingController();
  final TextEditingController _newCtrl = TextEditingController();
  final TextEditingController _confirmCtrl = TextEditingController();
  bool _obscureOld = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _isSaving = false;

  @override
  void dispose() {
    _oldCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _changePassword() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isSaving = true);
    await Future.delayed(const Duration(seconds: 1));
    if (!mounted) return;
    setState(() => _isSaving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Password changed successfully')),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Change password')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _oldCtrl,
                obscureText: _obscureOld,
                decoration: InputDecoration(
                  labelText: 'Current password',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureOld ? Icons.visibility : Icons.visibility_off,
                    ),
                    onPressed: () => setState(() => _obscureOld = !_obscureOld),
                  ),
                ),
                validator: (v) => (v == null || v.isEmpty)
                    ? 'Please enter current password'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _newCtrl,
                obscureText: _obscureNew,
                decoration: InputDecoration(
                  labelText: 'New password',
                  prefixIcon: const Icon(Icons.lock),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureNew ? Icons.visibility : Icons.visibility_off,
                    ),
                    onPressed: () => setState(() => _obscureNew = !_obscureNew),
                  ),
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) {
                    return 'Please enter new password';
                  }
                  if (v.length < 6) {
                    return 'Password must be at least 6 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _confirmCtrl,
                obscureText: _obscureConfirm,
                decoration: InputDecoration(
                  labelText: 'Confirm new password',
                  prefixIcon: const Icon(Icons.lock),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureConfirm ? Icons.visibility : Icons.visibility_off,
                    ),
                    onPressed: () =>
                        setState(() => _obscureConfirm = !_obscureConfirm),
                  ),
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) {
                    return 'Please confirm new password';
                  }
                  if (v != _newCtrl.text) {
                    return 'Passwords do not match';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _changePassword,
                  child: _isSaving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : const Text('Change password'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Reports & metrics replaced by a dedicated, API-driven page.
// See: pages/doctor/doctor_reports_page.dart
