import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;

/// API service for doctor app to interact with backend
class DoctorApiService {
  // Default base URL (fallback)
  static const String _defaultBaseUrl = 'http://127.0.0.1:8000/api';

  // Detected base URL (set after auto-detection)
  static String? _detectedBaseUrl;
  static bool _isDetecting = false;

  // Common ports to try for auto-detection. Prefer typical Django dev ports first.
  static const List<int> _commonPorts = [8000, 8001, 8002, 8080, 9001, 8003];

  // Get the base URL (detected or default)
  static String get baseUrl {
    // Check for dart-define first (highest priority)
    const dartDefineUrl = String.fromEnvironment(
      'BACKEND_BASE_URL',
      defaultValue: '',
    );
    if (dartDefineUrl.isNotEmpty) {
      if (_detectedBaseUrl != dartDefineUrl) {
        _detectedBaseUrl = dartDefineUrl;
        print(
          '[DoctorAPI] ✓ Using backend URL from dart-define: $dartDefineUrl',
        );
      }
      return dartDefineUrl;
    }

    // Use detected URL if available
    if (_detectedBaseUrl != null) {
      return _detectedBaseUrl!;
    }

    // Fallback to default
    return _defaultBaseUrl;
  }

  static const String _tokenKey = 'doctor_access_token';
  static const String _refreshTokenKey = 'doctor_refresh_token';

  String? _accessToken;
  String? _refreshToken;
  SharedPreferences? _prefs;

  /// Initialize and load saved tokens, and detect backend URL
  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
    _accessToken = _prefs?.getString(_tokenKey);
    _refreshToken = _prefs?.getString(_refreshTokenKey);

    // Auto-detect backend URL if not set via dart-define
    const dartDefineUrl = String.fromEnvironment(
      'BACKEND_BASE_URL',
      defaultValue: '',
    );
    if (dartDefineUrl.isEmpty) {
      await detectBackendUrl();
    }
  }

  /// Auto-detect backend URL by trying common ports
  static Future<String> detectBackendUrl() async {
    // If already detecting, wait for it
    while (_isDetecting) {
      await Future.delayed(const Duration(milliseconds: 100));
    }

    // If already detected, return it
    if (_detectedBaseUrl != null) {
      return _detectedBaseUrl!;
    }

    // Check dart-define first
    const dartDefineUrl = String.fromEnvironment(
      'BACKEND_BASE_URL',
      defaultValue: '',
    );
    if (dartDefineUrl.isNotEmpty) {
      _detectedBaseUrl = dartDefineUrl;
      print('[DoctorAPI] ✓ Using backend URL from dart-define: $dartDefineUrl');
      return dartDefineUrl;
    }

    _isDetecting = true;

    try {
      // Determine hosts to try based on platform. Prefer loopback IP first
      final hosts = <String>[];
      if (kIsWeb) {
        // For web, try 127.0.0.1 first (more consistent), then localhost
        hosts.add('127.0.0.1');
        hosts.add('localhost');
        print(
          '[DoctorAPI] ðŸ” Web platform detected - trying 127.0.0.1 and localhost',
        );
      } else if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        // For Android emulator, try 10.0.2.2 then 127.0.0.1
        hosts.add('10.0.2.2');
        hosts.add('127.0.0.1');
        print(
          '[DoctorAPI] ðŸ” Android detected - trying 10.0.2.2 (emulator) and 127.0.0.1',
        );
      } else {
        // For other platforms (iOS, desktop), use 127.0.0.1 then localhost
        hosts.add('127.0.0.1');
        hosts.add('localhost');
        print(
          '[DoctorAPI] ðŸ” Platform detected - trying 127.0.0.1 and localhost',
        );
      }

      print('[DoctorAPI] ðŸ” Will try ports: ${_commonPorts.join(", ")}');

      // Try each host and port combination
      for (final host in hosts) {
        for (final port in _commonPorts) {
          final testUrl = 'http://$host:$port/api';

          try {
            // Try health endpoint first
            final healthUrl = '$testUrl/health/';
            print('[DoctorAPI] ðŸ” Trying health: $healthUrl');

            final healthResponse = await http
                .get(Uri.parse(healthUrl))
                .timeout(
                  const Duration(seconds: 2),
                  onTimeout: () {
                    print(
                      '[DoctorAPI] â±ï¸ Timeout connecting to $healthUrl',
                    );
                    throw TimeoutException('Connection timeout');
                  },
                );

            if (healthResponse.statusCode == 200) {
              _detectedBaseUrl = testUrl;
              print('[DoctorAPI] ✓✓✓ Found backend at: $testUrl (health OK)');
              return testUrl;
            } else {
              print(
                '[DoctorAPI] âš ï¸ Health endpoint returned status ${healthResponse.statusCode} for $testUrl',
              );
              // If health returned anything other than 200, also try the API root before giving up
              final rootResponse = await http
                  .get(Uri.parse(testUrl))
                  .timeout(const Duration(seconds: 2));
              if (rootResponse.statusCode >= 200 &&
                  rootResponse.statusCode < 500) {
                _detectedBaseUrl = testUrl;
                print(
                  '[DoctorAPI] ✓ Found backend at: $testUrl (root reachable, status ${rootResponse.statusCode})',
                );
                return testUrl;
              }
            }
          } catch (e) {
            if (e is TimeoutException) {
              // Timeout - try next
              continue;
            }
            // Other errors - try next
            continue;
          }
        }
      }

      // If no backend found, use default
      print(
        '[DoctorAPI] âš ï¸ Could not detect backend, using default: $_defaultBaseUrl',
      );
      _detectedBaseUrl = _defaultBaseUrl;
      return _defaultBaseUrl;
    } finally {
      _isDetecting = false;
    }
  }

  /// Force re-detection of backend URL
  static Future<String> refreshBackendUrl() async {
    print('[DoctorAPI] ðŸ”„ Forcing backend URL re-detection...');
    _detectedBaseUrl = null;
    _isDetecting = false;
    return await detectBackendUrl();
  }

  /// Set the authentication token and save to storage
  Future<void> setAccessToken(String? token, {String? refreshToken}) async {
    _accessToken = token;
    if (refreshToken != null) {
      _refreshToken = refreshToken;
    }

    if (_prefs == null) {
      _prefs = await SharedPreferences.getInstance();
    }

    if (token != null) {
      await _prefs?.setString(_tokenKey, token);
      if (refreshToken != null) {
        await _prefs?.setString(_refreshTokenKey, refreshToken);
      }
    } else {
      await _prefs?.remove(_tokenKey);
      await _prefs?.remove(_refreshTokenKey);
    }
  }

  /// Clear authentication tokens
  Future<void> clearTokens() async {
    _accessToken = null;
    _refreshToken = null;
    if (_prefs == null) {
      _prefs = await SharedPreferences.getInstance();
    }
    await _prefs?.remove(_tokenKey);
    await _prefs?.remove(_refreshTokenKey);
  }

  /// Check if user is authenticated
  bool get isAuthenticated => _accessToken != null;

  /// Get the current access token
  String? get accessToken => _accessToken;

  /// Check if backend is available
  static Future<bool> checkBackendHealth() async {
    // Ensure we have a detected URL first
    if (_detectedBaseUrl == null) {
      await detectBackendUrl();
    }

    try {
      // Try health endpoint first (most reliable)
      try {
        final response = await http
            .get(Uri.parse('$baseUrl/health/'))
            .timeout(const Duration(seconds: 3));
        if (response.statusCode == 200) {
          print('[DoctorAPI] ✓ Backend health check passed');
          return true;
        }
      } catch (e) {
        // Health endpoint failed, try root
      }

      // Try API root
      final response = await http
          .get(Uri.parse('$baseUrl/'))
          .timeout(const Duration(seconds: 3));
      // Any response (even 404) means backend is reachable
      print(
        '[DoctorAPI] ✓ Backend is reachable (status: ${response.statusCode})',
      );
      return true;
    } catch (e) {
      // If root doesn't work, try the auth endpoint
      try {
        final response = await http
            .head(Uri.parse('$baseUrl/auth/token/'))
            .timeout(const Duration(seconds: 2));
        print('[DoctorAPI] ✓ Backend is reachable via auth endpoint');
        return true;
      } catch (e2) {
        // Connection error means backend is not available
        print('[DoctorAPI] âŒ Backend is not available: $e2');
        return false;
      }
    }
  }

  /// Get headers with authentication
  Map<String, String> _getHeaders() {
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (_accessToken != null) 'Authorization': 'Bearer $_accessToken',
    };
  }

  /// Handle API errors
  String _handleError(http.Response response) {
    try {
      final error = jsonDecode(response.body);
      // Try multiple possible error field names
      return error['detail'] ??
          error['error'] ??
          error['message'] ??
          error['non_field_errors']?.toString() ??
          (error is Map ? error.toString() : 'An error occurred');
    } catch (e) {
      // If JSON parsing fails, return the raw response body or status
      final body = response.body;
      if (body.isNotEmpty) {
        return 'HTTP ${response.statusCode}: ${body.substring(0, body.length > 200 ? 200 : body.length)}';
      }
      return 'HTTP ${response.statusCode}: ${response.reasonPhrase}';
    }
  }

  /// Refresh the access token using refresh token
  Future<bool> refreshAccessToken() async {
    if (_refreshToken == null) {
      print('[DoctorAPI] âŒ No refresh token available');
      return false;
    }

    try {
      print('[DoctorAPI] ðŸ”„ Attempting to refresh access token...');
      final response = await http
          .post(
            Uri.parse('$baseUrl/auth/token/refresh/'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({'refresh': _refreshToken}),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final newAccessToken = data['access'] as String?;
        if (newAccessToken != null) {
          await setAccessToken(newAccessToken);
          print('[DoctorAPI] ✓ Token refreshed successfully');
          return true;
        }
      } else {
        print(
          '[DoctorAPI] âŒ Token refresh failed: ${response.statusCode} - ${response.body}',
        );
        // Refresh token is invalid, clear all tokens
        await clearTokens();
        return false;
      }
    } catch (e) {
      print('[DoctorAPI] âŒ Token refresh error: $e');
      await clearTokens();
      return false;
    }
    return false;
  }

  /// Make an authenticated request with automatic token refresh
  Future<http.Response> _makeAuthenticatedRequest(
    Future<http.Response> Function() makeRequest,
  ) async {
    // First attempt
    var response = await makeRequest();

    // If 401, try to refresh token and retry once
    if (response.statusCode == 401) {
      print('[DoctorAPI] âš ï¸ Got 401, attempting token refresh...');
      final refreshed = await refreshAccessToken();
      if (refreshed) {
        // Retry the request with new token
        print('[DoctorAPI] ðŸ”„ Retrying request with new token...');
        response = await makeRequest();
      } else {
        // Token refresh failed, return the 401 response
        print('[DoctorAPI] âŒ Token refresh failed, returning 401');
      }
    }

    return response;
  }

  // ==================== DOCTOR NOTES ====================

  /// Get all doctor notes
  Future<List<Map<String, dynamic>>> getNotes({
    String? category,
    bool? isPinned,
  }) async {
    try {
      String url = '$baseUrl/doctor/notes/';
      List<String> params = [];
      if (category != null) params.add('category=$category');
      if (isPinned != null) params.add('is_pinned=$isPinned');
      if (params.isNotEmpty) url += '?${params.join('&')}';

      final response = await _makeAuthenticatedRequest(() async {
        return await http.get(Uri.parse(url), headers: _getHeaders());
      });

      if (response.statusCode == 200) {
        return List<Map<String, dynamic>>.from(jsonDecode(response.body));
      } else if (response.statusCode == 401) {
        await clearTokens();
        throw Exception('Session expired. Please log in again.');
      } else {
        throw Exception(_handleError(response));
      }
    } catch (e) {
      if (e.toString().contains('Session expired')) {
        rethrow;
      }
      throw Exception('Failed to fetch notes: $e');
    }
  }

  /// Create a new doctor note
  Future<Map<String, dynamic>> createNote({
    required String noteText,
    String? category,
    bool isPinned = false,
  }) async {
    if (!isAuthenticated) {
      throw Exception('Authentication required. Please log in to save notes.');
    }

    print(
      '[API] Creating note with token: ${_accessToken != null ? "${_accessToken!.substring(0, 20)}..." : "null"}',
    );

    try {
      final requestBody = {
        'note_text': noteText,
        if (category != null && category.isNotEmpty) 'category': category,
        'is_pinned': isPinned,
      };

      print('[API] Request URL: $baseUrl/doctor/notes/');
      print('[API] Request body: $requestBody');
      print('[API] Headers: ${_getHeaders()}');

      final response = await _makeAuthenticatedRequest(() async {
        return await http
            .post(
              Uri.parse('$baseUrl/doctor/notes/'),
              headers: _getHeaders(),
              body: jsonEncode(requestBody),
            )
            .timeout(const Duration(seconds: 10));
      });

      print('[API] Response status: ${response.statusCode}');
      print('[API] Response body: ${response.body}');

      if (response.statusCode == 201) {
        final result = jsonDecode(response.body) as Map<String, dynamic>;
        print('[API] ✓ Note created successfully: ID=${result['id']}');
        return result;
      } else if (response.statusCode == 401) {
        print('[API] âŒ Authentication failed (401)');
        await clearTokens();
        throw Exception('Session expired. Please log in again.');
      } else if (response.statusCode == 403) {
        print('[API] âŒ Permission denied (403)');
        final errorMsg = _handleError(response);
        throw Exception('Permission denied: $errorMsg');
      } else if (response.statusCode == 400) {
        print('[API] âŒ Bad request (400): ${response.body}');
        final errorMsg = _handleError(response);
        throw Exception('Invalid request: $errorMsg');
      } else {
        print('[API] âŒ Error ${response.statusCode}: ${response.body}');
        throw Exception(_handleError(response));
      }
    } on TimeoutException catch (e) {
      throw Exception(
        'Request timed out. Please check your connection and try again.',
      );
    } on FormatException catch (e) {
      throw Exception('Invalid response from server: $e');
    } catch (e) {
      final errorMsg = e.toString().toLowerCase();
      if (errorMsg.contains('socket') ||
          errorMsg.contains('connection') ||
          errorMsg.contains('network')) {
        throw Exception(
          'Network error: Unable to connect to backend. Please ensure the server is running.',
        );
      }
      throw Exception('Failed to create note: $e');
    }
  }

  /// Update a doctor note
  Future<Map<String, dynamic>> updateNote({
    required int id,
    String? noteText,
    String? category,
    bool? isPinned,
  }) async {
    try {
      final body = <String, dynamic>{};
      if (noteText != null) body['note_text'] = noteText;
      if (category != null) body['category'] = category;
      if (isPinned != null) body['is_pinned'] = isPinned;

      final response = await http.patch(
        Uri.parse('$baseUrl/doctor/notes/$id/'),
        headers: _getHeaders(),
        body: jsonEncode(body),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } else {
        throw Exception(_handleError(response));
      }
    } catch (e) {
      throw Exception('Failed to update note: $e');
    }
  }

  /// Delete a doctor note
  Future<void> deleteNote(int id) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/doctor/notes/$id/'),
        headers: _getHeaders(),
      );

      if (response.statusCode != 204 && response.statusCode != 200) {
        throw Exception(_handleError(response));
      }
    } catch (e) {
      throw Exception('Failed to delete note: $e');
    }
  }

  // ==================== CLINICAL NOTES ====================

  /// Get clinical notes for a patient
  Future<List<Map<String, dynamic>>> getClinicalNotes({
    int? patientId,
    int? consultId,
  }) async {
    try {
      String url = '$baseUrl/doctor/clinical-notes/';
      List<String> params = [];
      if (patientId != null) params.add('patient_id=$patientId');
      if (consultId != null) params.add('consult_id=$consultId');
      if (params.isNotEmpty) url += '?${params.join('&')}';

      final response = await _makeAuthenticatedRequest(() async {
        return await http.get(Uri.parse(url), headers: _getHeaders());
      });

      if (response.statusCode == 200) {
        return List<Map<String, dynamic>>.from(jsonDecode(response.body));
      } else if (response.statusCode == 401) {
        await clearTokens();
        throw Exception('Session expired. Please log in again.');
      } else {
        throw Exception(_handleError(response));
      }
    } catch (e) {
      if (e.toString().contains('Session expired')) {
        rethrow;
      }
      throw Exception('Failed to fetch clinical notes: $e');
    }
  }

  /// Create a new clinical note
  Future<Map<String, dynamic>> createClinicalNote({
    required int patientId,
    int? consultId,
    String? title,
    required String noteText,
    String? suggestions,
    String? dietCare,
    String? activityExercise,
  }) async {
    if (!isAuthenticated) {
      throw Exception(
        'Authentication required. Please log in to save clinical notes.',
      );
    }

    try {
      final requestBody = {'patient_id': patientId, 'note_text': noteText};
      if (consultId != null) requestBody['consult_id'] = consultId;
      if (title != null && title.isNotEmpty) requestBody['title'] = title;
      if (suggestions != null && suggestions.isNotEmpty)
        requestBody['suggestions'] = suggestions;
      if (dietCare != null && dietCare.isNotEmpty)
        requestBody['diet_care'] = dietCare;
      if (activityExercise != null && activityExercise.isNotEmpty)
        requestBody['activity_exercise'] = activityExercise;

      final response = await _makeAuthenticatedRequest(() async {
        return await http
            .post(
              Uri.parse('$baseUrl/doctor/clinical-notes/'),
              headers: _getHeaders(),
              body: jsonEncode(requestBody),
            )
            .timeout(const Duration(seconds: 10));
      });

      if (response.statusCode == 201) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } else if (response.statusCode == 401) {
        await clearTokens();
        throw Exception('Session expired. Please log in again.');
      } else {
        throw Exception(_handleError(response));
      }
    } catch (e) {
      if (e.toString().contains('Session expired')) {
        rethrow;
      }
      throw Exception('Failed to create clinical note: $e');
    }
  }

  /// Update a clinical note
  Future<Map<String, dynamic>> updateClinicalNote({
    required int id,
    String? title,
    String? noteText,
  }) async {
    if (!isAuthenticated) {
      throw Exception(
        'Authentication required. Please log in to update clinical notes.',
      );
    }

    try {
      final body = <String, dynamic>{};
      if (title != null) body['title'] = title;
      if (noteText != null) body['note_text'] = noteText;

      final response = await _makeAuthenticatedRequest(() async {
        return await http.patch(
          Uri.parse('$baseUrl/doctor/clinical-notes/$id/'),
          headers: _getHeaders(),
          body: jsonEncode(body),
        );
      });

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } else {
        throw Exception(_handleError(response));
      }
    } catch (e) {
      throw Exception('Failed to update clinical note: $e');
    }
  }

  /// Delete a clinical note
  Future<void> deleteClinicalNote(int id) async {
    try {
      final response = await _makeAuthenticatedRequest(() async {
        return await http.delete(
          Uri.parse('$baseUrl/doctor/clinical-notes/$id/'),
          headers: _getHeaders(),
        );
      });

      if (response.statusCode != 204 && response.statusCode != 200) {
        throw Exception(_handleError(response));
      }
    } catch (e) {
      throw Exception('Failed to delete clinical note: $e');
    }
  }

  // ==================== PRESCRIPTIONS ====================

  /// Get all prescriptions (optionally filtered by status or patient)
  Future<List<Map<String, dynamic>>> getPrescriptions({
    String? status,
    int? patientId,
  }) async {
    try {
      String url = '$baseUrl/doctor/prescriptions/';
      List<String> params = [];
      if (status != null) params.add('status=$status');
      if (patientId != null) params.add('patient_id=$patientId');
      if (params.isNotEmpty) url += '?${params.join('&')}';

      final response = await _makeAuthenticatedRequest(() async {
        return await http.get(Uri.parse(url), headers: _getHeaders());
      });

      if (response.statusCode == 200) {
        return List<Map<String, dynamic>>.from(jsonDecode(response.body));
      } else if (response.statusCode == 401) {
        await clearTokens();
        throw Exception('Session expired. Please log in again.');
      } else {
        throw Exception(_handleError(response));
      }
    } catch (e) {
      if (e.toString().contains('Session expired')) {
        rethrow;
      }
      throw Exception('Failed to fetch prescriptions: $e');
    }
  }

  /// Create a new prescription
  Future<Map<String, dynamic>> createPrescription({
    required int patientId,
    required String medication,
    String? strength,
    String? frequency,
    String? duration,
    String prescriptionType = 'new',
    String? instructions,
    String? remarks,
    String? pharmacyNotes,
    String? patientInstructions,
    int? sessionId,
  }) async {
    try {
      final body = <String, dynamic>{
        'patient': patientId,
        'medication': medication,
        'prescription_type': prescriptionType,
      };
      if (strength != null && strength.isNotEmpty) body['strength'] = strength;
      if (frequency != null && frequency.isNotEmpty)
        body['frequency'] = frequency;
      if (duration != null && duration.isNotEmpty) body['duration'] = duration;
      if (instructions != null && instructions.isNotEmpty)
        body['instructions'] = instructions;
      if (remarks != null && remarks.isNotEmpty) body['remarks'] = remarks;
      if (pharmacyNotes != null && pharmacyNotes.isNotEmpty)
        body['pharmacy_notes'] = pharmacyNotes;
      if (patientInstructions != null && patientInstructions.isNotEmpty) {
        body['patient_instructions'] = patientInstructions;
      }
      if (sessionId != null) body['session'] = sessionId;

      // Use authenticated request helper to handle token refresh
      final response = await _makeAuthenticatedRequest(() async {
        return await http.post(
          Uri.parse('$baseUrl/doctor/prescriptions/'),
          headers: _getHeaders(),
          body: jsonEncode(body),
        );
      });

      // If not found, some deployments mount the doctor views without the 'doctor' prefix.
      if (response.statusCode == 404) {
        // Try alternate path
        final altResponse = await _makeAuthenticatedRequest(() async {
          return await http.post(
            Uri.parse('$baseUrl/prescriptions/'),
            headers: _getHeaders(),
            body: jsonEncode(body),
          );
        });

        if (altResponse.statusCode == 201) {
          return jsonDecode(altResponse.body) as Map<String, dynamic>;
        }
        // If alt also failed, log details and propagate alt error
        print(
          '[DoctorAPI] âŒ Prescription create alt failed: ${altResponse.statusCode} ${altResponse.body}',
        );
        throw Exception(
          'Prescription create failed: HTTP ${altResponse.statusCode}: ${altResponse.body}',
        );
      }

      if (response.statusCode == 201) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } else if (response.statusCode == 401) {
        await clearTokens();
        throw Exception('Session expired. Please log in again.');
      } else if (response.statusCode == 403) {
        print(
          '[DoctorAPI] âŒ Prescription create forbidden: ${response.statusCode} ${response.body}',
        );
        throw Exception('Permission denied: ${_handleError(response)}');
      } else {
        print(
          '[DoctorAPI] âŒ Prescription create error: ${response.statusCode} ${response.body}',
        );
        throw Exception(
          'Prescription create failed: HTTP ${response.statusCode}: ${response.body}',
        );
      }
    } catch (e) {
      throw Exception('Failed to create prescription: $e');
    }
  }

  // signPrescription method removed - prescriptions are now automatically signed when created

  /// Get prescription history for a patient
  Future<List<Map<String, dynamic>>> getPrescriptionHistory(
    int patientId,
  ) async {
    try {
      final response = await _makeAuthenticatedRequest(() async {
        return await http.get(
          Uri.parse(
            '$baseUrl/doctor/prescriptions/history/?patient_id=$patientId',
          ),
          headers: _getHeaders(),
        );
      });

      if (response.statusCode == 200) {
        return List<Map<String, dynamic>>.from(jsonDecode(response.body));
      } else if (response.statusCode == 401) {
        await clearTokens();
        throw Exception('Session expired. Please log in again.');
      } else {
        throw Exception(_handleError(response));
      }
    } catch (e) {
      if (e.toString().contains('Session expired')) {
        rethrow;
      }
      throw Exception('Failed to fetch prescription history: $e');
    }
  }

  // ==================== APPOINTMENTS ====================

  /// Get all doctor appointments (sessions)
  Future<List<Map<String, dynamic>>> getAppointments({
    String? status, // 'upcoming', 'completed', 'today'
  }) async {
    try {
      String url = '$baseUrl/doctor/appointments/';
      if (status != null && status.isNotEmpty) {
        url += '?status=$status';
      }

      final response = await _makeAuthenticatedRequest(() async {
        return await http.get(Uri.parse(url), headers: _getHeaders());
      });

      if (response.statusCode == 200) {
        return List<Map<String, dynamic>>.from(jsonDecode(response.body));
      } else if (response.statusCode == 401) {
        await clearTokens();
        throw Exception('Session expired. Please log in again.');
      } else {
        throw Exception(_handleError(response));
      }
    } catch (e) {
      if (e.toString().contains('Session expired')) {
        rethrow;
      }
      throw Exception('Failed to fetch appointments: $e');
    }
  }

  /// Update appointment (session) fields such as status
  Future<Map<String, dynamic>> updateAppointment({
    required int appointmentId,
    String? status,
    String? notes,
  }) async {
    try {
      // The backend exposes session end via the sessions endpoint
      // POST /api/sessions/<id>/end/ will mark a session/chat as completed.
      final response = await _makeAuthenticatedRequest(() async {
        return await http.post(
          Uri.parse('$baseUrl/sessions/$appointmentId/end/'),
          headers: _getHeaders(),
        );
      });

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } else if (response.statusCode == 401) {
        await clearTokens();
        throw Exception('Session expired. Please log in again.');
      } else if (response.statusCode == 404) {
        throw Exception('Session not found: ${response.body}');
      } else {
        throw Exception(_handleError(response));
      }
    } catch (e) {
      throw Exception('Failed to update appointment: $e');
    }
  }

  // ==================== AVAILABILITY ====================

  /// Get all doctor time slots
  Future<List<Map<String, dynamic>>> getTimeSlots({
    String? date, // Format: YYYY-MM-DD
    String? startDate, // Format: YYYY-MM-DD
    String? endDate, // Format: YYYY-MM-DD
    bool? isAvailable,
  }) async {
    try {
      String url = '$baseUrl/doctor/time-slots/';
      List<String> params = [];
      if (date != null) params.add('date=$date');
      if (startDate != null) params.add('start_date=$startDate');
      if (endDate != null) params.add('end_date=$endDate');
      if (isAvailable != null) params.add('is_available=$isAvailable');
      if (params.isNotEmpty) url += '?${params.join('&')}';

      final response = await _makeAuthenticatedRequest(() async {
        return await http.get(Uri.parse(url), headers: _getHeaders());
      });

      if (response.statusCode == 200) {
        return List<Map<String, dynamic>>.from(jsonDecode(response.body));
      } else if (response.statusCode == 401) {
        await clearTokens();
        throw Exception('Session expired. Please log in again.');
      } else {
        throw Exception(_handleError(response));
      }
    } catch (e) {
      if (e.toString().contains('Session expired')) {
        rethrow;
      }
      throw Exception('Failed to fetch time slots: $e');
    }
  }

  /// Create a new time slot
  Future<Map<String, dynamic>> createTimeSlot({
    required String date, // Format: YYYY-MM-DD
    required String startTime,
    required String endTime,
    int sessionDurationMinutes = 30,
    bool isAvailable = true,
  }) async {
    try {
      final body = {
        'date': date,
        'start_time': startTime,
        'end_time': endTime,
        'session_duration_minutes': sessionDurationMinutes,
        'is_available': isAvailable,
      };

      final response = await _makeAuthenticatedRequest(() async {
        return await http.post(
          Uri.parse('$baseUrl/doctor/time-slots/'),
          headers: _getHeaders(),
          body: jsonEncode(body),
        );
      });

      if (response.statusCode == 201) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } else if (response.statusCode == 401) {
        await clearTokens();
        throw Exception('Session expired. Please log in again.');
      } else {
        throw Exception(_handleError(response));
      }
    } catch (e) {
      if (e.toString().contains('Session expired')) {
        rethrow;
      }
      throw Exception('Failed to create time slot: $e');
    }
  }

  /// Update a time slot
  Future<Map<String, dynamic>> updateTimeSlot({
    required int id,
    String? date, // Format: YYYY-MM-DD
    String? startTime,
    String? endTime,
    int? sessionDurationMinutes,
    double? consultationCost,
    bool? isAvailable,
  }) async {
    try {
      final body = <String, dynamic>{};
      if (date != null) body['date'] = date;
      if (startTime != null) body['start_time'] = startTime;
      if (endTime != null) body['end_time'] = endTime;
      if (sessionDurationMinutes != null)
        body['session_duration_minutes'] = sessionDurationMinutes;
      if (consultationCost != null)
        body['consultation_cost'] = consultationCost.toStringAsFixed(2);
      if (isAvailable != null) body['is_available'] = isAvailable;

      final response = await http.patch(
        Uri.parse('$baseUrl/doctor/time-slots/$id/'),
        headers: _getHeaders(),
        body: jsonEncode(body),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } else {
        throw Exception(_handleError(response));
      }
    } catch (e) {
      throw Exception('Failed to update time slot: $e');
    }
  }

  /// Delete a time slot
  Future<void> deleteTimeSlot(int id) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/doctor/time-slots/$id/'),
        headers: _getHeaders(),
      );

      if (response.statusCode != 204) {
        throw Exception(_handleError(response));
      }
    } catch (e) {
      throw Exception('Failed to delete time slot: $e');
    }
  }

  // ==================== FOLLOW-UPS ====================

  /// Get all follow-ups (optionally filtered)
  Future<List<Map<String, dynamic>>> getFollowUps({
    String? status,
    int? patientId,
    String? startDate,
    String? endDate,
  }) async {
    try {
      String url = '$baseUrl/doctor/follow-ups/';
      List<String> params = [];
      if (status != null) params.add('status=$status');
      if (patientId != null) params.add('patient_id=$patientId');
      if (startDate != null) params.add('start_date=$startDate');
      if (endDate != null) params.add('end_date=$endDate');
      if (params.isNotEmpty) url += '?${params.join('&')}';

      final response = await http.get(Uri.parse(url), headers: _getHeaders());

      if (response.statusCode == 200) {
        return List<Map<String, dynamic>>.from(jsonDecode(response.body));
      } else {
        throw Exception(_handleError(response));
      }
    } catch (e) {
      throw Exception('Failed to fetch follow-ups: $e');
    }
  }

  /// Create a new follow-up
  Future<Map<String, dynamic>> createFollowUp({
    required int patientId,
    required String scheduledDate, // ISO 8601 format
    String? reason,
    String status = 'scheduled',
    int? originalPrescriptionId,
    String? notes,
  }) async {
    try {
      final body = <String, dynamic>{
        'patient': patientId,
        'scheduled_date': scheduledDate,
        'status': status,
      };
      if (reason != null && reason.isNotEmpty) body['reason'] = reason;
      if (originalPrescriptionId != null)
        body['original_prescription'] = originalPrescriptionId;
      if (notes != null && notes.isNotEmpty) body['notes'] = notes;

      final response = await http.post(
        Uri.parse('$baseUrl/doctor/follow-ups/'),
        headers: _getHeaders(),
        body: jsonEncode(body),
      );

      if (response.statusCode == 201) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } else {
        throw Exception(_handleError(response));
      }
    } catch (e) {
      throw Exception('Failed to create follow-up: $e');
    }
  }

  /// Update a follow-up
  Future<Map<String, dynamic>> updateFollowUp({
    required int id,
    String? scheduledDate,
    String? reason,
    String? status,
    String? notes,
  }) async {
    try {
      final body = <String, dynamic>{};
      if (scheduledDate != null) body['scheduled_date'] = scheduledDate;
      if (reason != null) body['reason'] = reason;
      if (status != null) body['status'] = status;
      if (notes != null) body['notes'] = notes;

      final response = await http.patch(
        Uri.parse('$baseUrl/doctor/follow-ups/$id/'),
        headers: _getHeaders(),
        body: jsonEncode(body),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } else {
        throw Exception(_handleError(response));
      }
    } catch (e) {
      throw Exception('Failed to update follow-up: $e');
    }
  }

  /// Delete a follow-up
  Future<void> deleteFollowUp(int id) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/doctor/follow-ups/$id/'),
        headers: _getHeaders(),
      );

      if (response.statusCode != 204 && response.statusCode != 200) {
        throw Exception(_handleError(response));
      }
    } catch (e) {
      throw Exception('Failed to delete follow-up: $e');
    }
  }

  // ==================== DOCTOR PROFILE ====================

  /// Get doctor profile
  Future<Map<String, dynamic>> getProfile() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/doctor/profile/'),
        headers: _getHeaders(),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } else {
        throw Exception(_handleError(response));
      }
    } catch (e) {
      throw Exception('Failed to fetch profile: $e');
    }
  }

  /// Get aggregated statistics for the current doctor
  Future<Map<String, dynamic>> getStats() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/doctor/stats/'),
        headers: _getHeaders(),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } else if (response.statusCode == 401) {
        await clearTokens();
        throw Exception('Session expired. Please log in again.');
      } else {
        throw Exception(_handleError(response));
      }
    } catch (e) {
      if (e.toString().contains('Session expired')) {
        rethrow;
      }
      throw Exception('Failed to fetch doctor stats: $e');
    }
  }

  /// Update doctor profile (including is_available status)
  Future<Map<String, dynamic>> updateProfile({
    bool? isAvailable,
    String? specialization,
    String? bio,
    List<String>? languages,
  }) async {
    try {
      final body = <String, dynamic>{};
      if (isAvailable != null) body['is_available'] = isAvailable;
      if (specialization != null) body['specialization'] = specialization;
      if (bio != null) body['bio'] = bio;
      if (languages != null) body['languages'] = languages;

      final response = await http.patch(
        Uri.parse('$baseUrl/doctor/profile/'),
        headers: _getHeaders(),
        body: jsonEncode(body),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } else {
        throw Exception(_handleError(response));
      }
    } catch (e) {
      throw Exception('Failed to update profile: $e');
    }
  }

  // ==================== CALLS ====================

  /// Get queued calls for the doctor
  Future<List<Map<String, dynamic>>> getQueuedCalls() async {
    try {
      final response = await _makeAuthenticatedRequest(() async {
        return await http.get(
          Uri.parse('$baseUrl/calls/'),
          headers: _getHeaders(),
        );
      });

      if (response.statusCode == 200) {
        final allCalls = List<Map<String, dynamic>>.from(
          jsonDecode(response.body),
        );
        // Filter for ringing or scheduled calls only
        return allCalls.where((call) {
          final status = call['status'] as String?;
          return status == 'ringing' || status == 'scheduled';
        }).toList();
      } else if (response.statusCode == 401) {
        await clearTokens();
        throw Exception('Session expired. Please log in again.');
      } else {
        throw Exception(_handleError(response));
      }
    } catch (e) {
      if (e.toString().contains('Session expired')) {
        rethrow;
      }
      throw Exception('Failed to fetch queued calls: $e');
    }
  }

  /// Accept a call
  Future<Map<String, dynamic>> acceptCall(int callId) async {
    try {
      final response = await _makeAuthenticatedRequest(() async {
        return await http.patch(
          Uri.parse('$baseUrl/calls/$callId/accept/'),
          headers: _getHeaders(),
        );
      });

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } else if (response.statusCode == 401) {
        await clearTokens();
        throw Exception('Session expired. Please log in again.');
      } else {
        throw Exception(_handleError(response));
      }
    } catch (e) {
      if (e.toString().contains('Session expired')) {
        rethrow;
      }
      throw Exception('Failed to accept call: $e');
    }
  }
}
