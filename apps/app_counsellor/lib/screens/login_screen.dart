import 'dart:async';
import 'package:flutter/material.dart';
import 'package:common/api/api_client.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'counselor_dashboard.dart';
// Signup removed - counsellors can only be created by admin

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final ApiClient _api = ApiClient();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  bool _loading = false;
  bool _rememberMe = false;
  bool _obscurePassword = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadSavedCredentials();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _loadSavedCredentials() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedUsername = prefs.getString('counsellor_saved_username');
      final rememberMe = prefs.getBool('counsellor_remember_me') ?? false;
      
      if (rememberMe && savedUsername != null) {
        final savedPassword = await _secureStorage.read(key: 'counsellor_saved_password');
        setState(() {
          _usernameController.text = savedUsername;
          if (savedPassword != null) {
            _passwordController.text = savedPassword;
          }
          _rememberMe = true;
        });
      }
    } catch (e) {
      // Ignore errors when loading saved credentials
      print('Error loading saved credentials: $e');
    }
  }

  Future<void> _saveCredentials() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_rememberMe) {
        await prefs.setString('counsellor_saved_username', _usernameController.text.trim());
        await _secureStorage.write(
          key: 'counsellor_saved_password',
          value: _passwordController.text,
        );
        await prefs.setBool('counsellor_remember_me', true);
      } else {
        await prefs.remove('counsellor_saved_username');
        await _secureStorage.delete(key: 'counsellor_saved_password');
        await prefs.setBool('counsellor_remember_me', false);
      }
    } catch (e) {
      // Ignore errors when saving credentials
      print('Error saving credentials: $e');
    }
  }

  Future<void> _login() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      // Check backend health before attempting login
      final isBackendHealthy = await ApiClient.checkBackendHealth();
      if (!isBackendHealthy) {
        // Try to re-detect backend port
        await ApiClient.refreshBackendPort();
        final retryHealth = await ApiClient.checkBackendHealth();
        if (!retryHealth) {
          if (!mounted) return;
          setState(() {
            _loading = false;
            final currentBase = ApiClient.getCurrentBaseUrl();
            _error = 'Cannot connect to backend server.\n\n'
                'Current backend URL: $currentBase\n\n'
                'Please ensure:\n'
                '1. Backend is running on http://localhost:8000\n'
                '2. CORS is enabled on the backend\n'
                '3. No firewall is blocking the connection\n\n'
                'If backend is on a different port, restart the app.';
          });
          return;
        }
      }

      final (success, error) = await _api.login(
        _usernameController.text.trim(),
        _passwordController.text,
      );

      if (!mounted) return;

      if (success) {
        // Save credentials if "Remember me" is checked
        await _saveCredentials();
        
        // Verify user is a counselor
        try {
          await _api.getCounsellorProfile().timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw TimeoutException('Profile check timed out'),
          );
          if (mounted) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const CounselorDashboard()),
            );
          }
        } catch (e) {
          // Not a counselor, logout and show error
          await _api.logout();
          if (mounted) {
            setState(() {
              _loading = false;
              if (e is TimeoutException) {
                _error = 'Connection timed out. Please check your network and try again.';
              } else {
                _error = 'Access denied. Counselor account required.';
              }
            });
          }
        }
      } else {
        setState(() {
          _loading = false;
          _error = error ?? 'Login failed';
        });
      }
    } on TimeoutException {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Request timed out. Please check your connection and try again.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        final errorMsg = e.toString();
        if (errorMsg.contains('SocketException') || errorMsg.contains('Failed to fetch')) {
          _error = 'Cannot connect to backend server. Please ensure:\n1. Backend is running on http://localhost:8000\n2. CORS is enabled on the backend\n3. No firewall is blocking the connection';
        } else {
          _error = 'Failed to connect: $e';
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Counselor Portal',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Sign in to manage your sessions',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.grey[600],
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _usernameController,
                    decoration: const InputDecoration(
                      labelText: 'Username',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.person),
                      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter your username';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _passwordController,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.lock),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword ? Icons.visibility : Icons.visibility_off,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    obscureText: _obscurePassword,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter your password';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                    Checkbox(
                      value: _rememberMe,
                      onChanged: (value) {
                        setState(() {
                          _rememberMe = value ?? false;
                        });
                      },
                    ),
                    const Text(
                      'Remember me',
                      style: TextStyle(fontSize: 14),
                    ),
                  ],
                ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.red.shade300),
                      ),
                      child: Text(
                        _error!,
                        style: TextStyle(color: Colors.red.shade700),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _loading ? null : _login,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: _loading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Login'),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

