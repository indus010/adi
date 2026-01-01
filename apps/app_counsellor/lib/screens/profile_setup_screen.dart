import 'package:flutter/material.dart';
import 'package:common/api/api_client.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final ApiClient _api = ApiClient();
  
  bool _loading = true;
  bool _saving = false;
  String? _error;
  
  // Controllers
  late TextEditingController _specializationController;
  late TextEditingController _bioController;
  late TextEditingController _phoneController;
  late TextEditingController _experienceController;
  
  // Profile data
  Map<String, dynamic>? _profile;
  List<String> _languages = [];
  bool _isAvailable = true;

  @override
  void initState() {
    super.initState();
    _specializationController = TextEditingController();
    _bioController = TextEditingController();
    _phoneController = TextEditingController();
    _experienceController = TextEditingController();
    _loadProfile();
  }

  @override
  void dispose() {
    _specializationController.dispose();
    _bioController.dispose();
    _phoneController.dispose();
    _experienceController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final profile = await _api.getCounsellorProfile();
      setState(() {
        _profile = profile;
        _specializationController.text = profile['specialization'] ?? '';
        _bioController.text = profile['bio'] ?? '';
        _phoneController.text = profile['phone'] ?? '';
        _experienceController.text = profile['experience_years']?.toString() ?? '0';
        _languages = List<String>.from(profile['languages'] ?? []);
        _isAvailable = profile['is_available'] ?? true;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final experienceYears = _experienceController.text.isNotEmpty
          ? int.tryParse(_experienceController.text) ?? 0
          : 0;

      await _api.updateCounsellorProfile(
        specialization: _specializationController.text.trim().isNotEmpty
            ? _specializationController.text.trim()
            : null,
        bio: _bioController.text.trim().isNotEmpty
            ? _bioController.text.trim()
            : null,
        experienceYears: experienceYears > 0 ? experienceYears : null,
        languages: _languages.isNotEmpty ? _languages : null,
        isAvailable: _isAvailable,
        phone: _phoneController.text.trim().isNotEmpty
            ? _phoneController.text.trim()
            : null,
      );

      if (!mounted) return;
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile updated successfully!'),
          backgroundColor: Colors.green,
        ),
      );
      
      // Reload profile to get updated data
      await _loadProfile();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update profile: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile Setup'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null && _profile == null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, size: 64, color: Colors.red.shade300),
                      const SizedBox(height: 16),
                      Text(
                        'Error loading profile',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _error!,
                        style: TextStyle(color: Colors.grey[600]),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: _loadProfile,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : SingleChildScrollView(
                  padding: EdgeInsets.all(isMobile ? 16 : 24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: isMobile ? double.infinity : 800),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Profile Photo Section
                            Center(
                              child: Stack(
                                children: [
                                  CircleAvatar(
                                    radius: isMobile ? 50 : 60,
                                    backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                                    child: Text(
                                      _profile?['full_name']?.toString().substring(0, 1).toUpperCase() ?? 
                                      _profile?['username']?.toString().substring(0, 1).toUpperCase() ?? 'C',
                                      style: TextStyle(
                                        fontSize: isMobile ? 40 : 48,
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    bottom: 0,
                                    right: 0,
                                    child: CircleAvatar(
                                      radius: isMobile ? 18 : 20,
                                      backgroundColor: Theme.of(context).colorScheme.primary,
                                      child: IconButton(
                                        icon: Icon(Icons.camera_alt, size: isMobile ? 18 : 20, color: Colors.white),
                                        onPressed: _uploadPhoto,
                                        padding: EdgeInsets.zero,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: isMobile ? 20 : 24),
                            
                            // Basic Information Card
                            Card(
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(isMobile ? 16 : 12),
                              ),
                              child: Padding(
                                padding: EdgeInsets.all(isMobile ? 16 : 24),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.person_outline,
                                          color: Theme.of(context).colorScheme.primary,
                                          size: isMobile ? 20 : 24,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          'Basic Information',
                                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                                fontWeight: FontWeight.bold,
                                                fontSize: isMobile ? 18 : null,
                                              ),
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: isMobile ? 20 : 24),
                                    
                                    // Username (read-only - set by admin)
                                    TextFormField(
                                      initialValue: _profile?['username'] ?? '',
                                      decoration: InputDecoration(
                                        labelText: 'Username',
                                        hintText: 'Username (set by admin)',
                                        prefixIcon: const Icon(Icons.badge_outlined),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(isMobile ? 12 : 12),
                                        ),
                                        filled: true,
                                        fillColor: Colors.grey.shade50,
                                        contentPadding: EdgeInsets.symmetric(
                                          horizontal: isMobile ? 12 : 16,
                                          vertical: isMobile ? 14 : 16,
                                        ),
                                        helperText: 'Username is set by admin and cannot be changed',
                                        helperMaxLines: 2,
                                      ),
                                      enabled: false,
                                    ),
                                    SizedBox(height: isMobile ? 12 : 16),
                                    
                                    // Full Name (read-only)
                                    TextFormField(
                                      initialValue: _profile?['full_name'] ?? _profile?['username'] ?? '',
                                      decoration: InputDecoration(
                                        labelText: 'Full Name',
                                        prefixIcon: const Icon(Icons.person),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(isMobile ? 12 : 12),
                                        ),
                                        filled: true,
                                        fillColor: Colors.grey.shade50,
                                        contentPadding: EdgeInsets.symmetric(
                                          horizontal: isMobile ? 12 : 16,
                                          vertical: isMobile ? 14 : 16,
                                        ),
                                      ),
                                      enabled: false,
                                    ),
                                    SizedBox(height: isMobile ? 12 : 16),
                                    
                                    // Email (read-only)
                                    TextFormField(
                                      initialValue: _profile?['email'] ?? '',
                                      decoration: InputDecoration(
                                        labelText: 'Email',
                                        prefixIcon: const Icon(Icons.email_outlined),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(isMobile ? 12 : 12),
                                        ),
                                        filled: true,
                                        fillColor: Colors.grey.shade50,
                                        contentPadding: EdgeInsets.symmetric(
                                          horizontal: isMobile ? 12 : 16,
                                          vertical: isMobile ? 14 : 16,
                                        ),
                                      ),
                                      enabled: false,
                                    ),
                                    SizedBox(height: isMobile ? 12 : 16),
                                    
                                    // Phone
                                    TextFormField(
                                      controller: _phoneController,
                                      decoration: InputDecoration(
                                        labelText: 'Phone',
                                        hintText: 'Enter your phone number',
                                        prefixIcon: const Icon(Icons.phone_outlined),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(isMobile ? 12 : 12),
                                        ),
                                        filled: true,
                                        fillColor: Colors.white,
                                        contentPadding: EdgeInsets.symmetric(
                                          horizontal: isMobile ? 12 : 16,
                                          vertical: isMobile ? 14 : 16,
                                        ),
                                      ),
                                      keyboardType: TextInputType.phone,
                                    ),
                                    SizedBox(height: isMobile ? 12 : 16),
                                    
                                    // Specialization
                                    TextFormField(
                                      controller: _specializationController,
                                      decoration: InputDecoration(
                                        labelText: 'Specialization',
                                        hintText: 'e.g., Anxiety & Depression, Family Therapy',
                                        prefixIcon: const Icon(Icons.medical_services_outlined),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(isMobile ? 12 : 12),
                                        ),
                                        filled: true,
                                        fillColor: Colors.white,
                                        contentPadding: EdgeInsets.symmetric(
                                          horizontal: isMobile ? 12 : 16,
                                          vertical: isMobile ? 14 : 16,
                                        ),
                                      ),
                                      validator: (value) {
                                        if (value == null || value.trim().isEmpty) {
                                          return 'Specialization is required';
                                        }
                                        return null;
                                      },
                                    ),
                                    SizedBox(height: isMobile ? 12 : 16),
                                    
                                    // Experience Years
                                    TextFormField(
                                      controller: _experienceController,
                                      decoration: InputDecoration(
                                        labelText: 'Experience (Years)',
                                        hintText: 'Enter years of experience',
                                        prefixIcon: const Icon(Icons.calendar_today_outlined),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(isMobile ? 12 : 12),
                                        ),
                                        filled: true,
                                        fillColor: Colors.white,
                                        contentPadding: EdgeInsets.symmetric(
                                          horizontal: isMobile ? 12 : 16,
                                          vertical: isMobile ? 14 : 16,
                                        ),
                                      ),
                                      keyboardType: TextInputType.number,
                                      validator: (value) {
                                        if (value != null && value.isNotEmpty) {
                                          final years = int.tryParse(value);
                                          if (years == null || years < 0 || years > 100) {
                                            return 'Please enter a valid number (0-100)';
                                          }
                                        }
                                        return null;
                                      },
                                    ),
                                    SizedBox(height: isMobile ? 12 : 16),
                                    
                                    // Bio
                                    TextFormField(
                                      controller: _bioController,
                                      decoration: InputDecoration(
                                        labelText: 'Bio',
                                        hintText: 'Tell clients about yourself, your approach, and expertise...',
                                        prefixIcon: const Icon(Icons.description_outlined),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(isMobile ? 12 : 12),
                                        ),
                                        filled: true,
                                        fillColor: Colors.white,
                                        contentPadding: EdgeInsets.symmetric(
                                          horizontal: isMobile ? 12 : 16,
                                          vertical: isMobile ? 14 : 16,
                                        ),
                                        alignLabelWithHint: true,
                                      ),
                                      maxLines: isMobile ? 4 : 4,
                                      minLines: isMobile ? 3 : 3,
                                      maxLength: 2000,
                                      validator: (value) {
                                        if (value == null || value.trim().isEmpty) {
                                          return 'Bio is required';
                                        }
                                        return null;
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            SizedBox(height: isMobile ? 16 : 24),
                            
                            // Languages Section
                            Card(
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(isMobile ? 16 : 12),
                              ),
                              child: Padding(
                                padding: EdgeInsets.all(isMobile ? 16 : 24),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Flexible(
                                          child: Row(
                                            children: [
                                              Icon(
                                                Icons.language,
                                                color: Theme.of(context).colorScheme.primary,
                                                size: isMobile ? 20 : 24,
                                              ),
                                              const SizedBox(width: 8),
                                              Flexible(
                                                child: Text(
                                                  'Languages',
                                                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                                        fontWeight: FontWeight.bold,
                                                        fontSize: isMobile ? 18 : null,
                                                      ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (!isMobile)
                                          TextButton.icon(
                                            onPressed: _addLanguage,
                                            icon: const Icon(Icons.add),
                                            label: const Text('Add Language'),
                                          )
                                        else
                                          IconButton(
                                            onPressed: _addLanguage,
                                            icon: const Icon(Icons.add_circle_outline),
                                            tooltip: 'Add Language',
                                          ),
                                      ],
                                    ),
                                    SizedBox(height: isMobile ? 12 : 16),
                                    if (_languages.isEmpty)
                                      Container(
                                        padding: EdgeInsets.all(isMobile ? 16 : 24),
                                        decoration: BoxDecoration(
                                          color: Colors.grey.shade50,
                                          borderRadius: BorderRadius.circular(isMobile ? 12 : 12),
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(Icons.info_outline, color: Colors.grey[600], size: isMobile ? 20 : 24),
                                            SizedBox(width: isMobile ? 8 : 12),
                                            Expanded(
                                              child: Text(
                                                isMobile
                                                    ? 'No languages added yet. Tap + to add languages.'
                                                    : 'No languages added yet. Click "Add Language" to add languages you speak.',
                                                style: TextStyle(
                                                  color: Colors.grey[600],
                                                  fontSize: isMobile ? 13 : null,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      )
                                    else
                                      Wrap(
                                        spacing: isMobile ? 6 : 8,
                                        runSpacing: isMobile ? 6 : 8,
                                        children: _languages.map((lang) {
                                          return Chip(
                                            label: Text(
                                              lang,
                                              style: TextStyle(fontSize: isMobile ? 13 : null),
                                            ),
                                            onDeleted: () {
                                              setState(() {
                                                _languages.remove(lang);
                                              });
                                            },
                                            deleteIcon: Icon(Icons.close, size: isMobile ? 16 : 18),
                                            padding: EdgeInsets.symmetric(
                                              horizontal: isMobile ? 8 : 12,
                                            ),
                                          );
                                        }).toList(),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            SizedBox(height: isMobile ? 16 : 24),
                            
                            // Availability Section
                            Card(
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(isMobile ? 16 : 12),
                              ),
                              child: Padding(
                                padding: EdgeInsets.all(isMobile ? 16 : 24),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.schedule,
                                          color: Theme.of(context).colorScheme.primary,
                                          size: isMobile ? 20 : 24,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          'Availability',
                                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                                fontWeight: FontWeight.bold,
                                                fontSize: isMobile ? 18 : null,
                                              ),
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: isMobile ? 12 : 16),
                                    SwitchListTile(
                                      title: Text(
                                        'Available for Sessions',
                                        style: TextStyle(fontSize: isMobile ? 15 : null),
                                      ),
                                      subtitle: Text(
                                        _isAvailable
                                            ? 'You are currently available to accept new sessions'
                                            : 'You are currently unavailable',
                                        style: TextStyle(
                                          color: Colors.grey[600],
                                          fontSize: isMobile ? 12 : null,
                                        ),
                                      ),
                                      value: _isAvailable,
                                      onChanged: (value) {
                                        setState(() {
                                          _isAvailable = value;
                                        });
                                      },
                                      contentPadding: EdgeInsets.zero,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            SizedBox(height: isMobile ? 16 : 24),
                            
                            // Account Status Card
                            Card(
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(isMobile ? 16 : 12),
                              ),
                              child: Padding(
                                padding: EdgeInsets.all(isMobile ? 16 : 24),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.info_outline,
                                          color: Theme.of(context).colorScheme.primary,
                                          size: isMobile ? 20 : 24,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          'Account Status',
                                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                                fontWeight: FontWeight.bold,
                                                fontSize: isMobile ? 18 : null,
                                              ),
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: isMobile ? 12 : 16),
                                    _buildStatusRow(
                                      'Profile Completion',
                                      _specializationController.text.isNotEmpty &&
                                          _bioController.text.isNotEmpty,
                                      isMobile: isMobile,
                                    ),
                                    SizedBox(height: isMobile ? 16 : 24),
                                    _buildStatusRow('Email Verified', true, isMobile: isMobile),
                                    SizedBox(height: isMobile ? 16 : 24),
                                    _buildStatusRow('Account Active', _profile?['is_available'] ?? false, isMobile: isMobile),
                                    SizedBox(height: isMobile ? 16 : 24),
                                    _buildStatusRow('Availability Set', _isAvailable, isMobile: isMobile),
                                  ],
                                ),
                              ),
                            ),
                            SizedBox(height: isMobile ? 24 : 32),
                            
                            // Save Button (bottom)
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: _saving ? null : _saveProfile,
                                icon: _saving
                                    ? SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                      )
                                    : const Icon(Icons.save),
                                label: Text(_saving ? 'Saving...' : 'Save Profile'),
                                style: FilledButton.styleFrom(
                                  padding: EdgeInsets.symmetric(
                                    vertical: isMobile ? 14 : 16,
                                    horizontal: isMobile ? 16 : 24,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(isMobile ? 12 : 12),
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(height: isMobile ? 16 : 24),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
    );
  }

  Widget _buildStatusRow(String label, bool isComplete, {bool isMobile = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            style: TextStyle(
              fontSize: isMobile ? 14 : 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isComplete ? Icons.check_circle : Icons.radio_button_unchecked,
              color: isComplete ? Colors.green : Colors.grey,
              size: isMobile ? 20 : 24,
            ),
            SizedBox(width: isMobile ? 6 : 8),
            Text(
              isComplete ? 'Complete' : 'Pending',
              style: TextStyle(
                color: isComplete ? Colors.green : Colors.grey,
                fontWeight: FontWeight.w500,
                fontSize: isMobile ? 13 : null,
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _uploadPhoto() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Upload Photo'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Take Photo'),
              onTap: () {
                Navigator.pop(context);
                // TODO: Implement camera
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Photo upload feature coming soon')),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Choose from Gallery'),
              onTap: () {
                Navigator.pop(context);
                // TODO: Implement gallery picker
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Photo upload feature coming soon')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _addLanguage() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Language'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Language',
            hintText: 'e.g., English, Spanish, French',
            border: OutlineInputBorder(),
          ),
          autofocus: true,
          onSubmitted: (value) {
            if (value.trim().isNotEmpty && !_languages.contains(value.trim())) {
              setState(() {
                _languages.add(value.trim());
              });
              Navigator.pop(context);
            }
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                final lang = controller.text.trim();
                if (!_languages.contains(lang)) {
                  setState(() {
                    _languages.add(lang);
                  });
                  Navigator.pop(context);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Language already added')),
                  );
                }
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}
