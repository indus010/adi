import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:common/api/api_client.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../widgets/base_scaffold.dart';
import '../utils/responsive.dart';
import '../widgets/overview_card.dart';

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  final ApiClient _api = ApiClient();
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _users = [];
  String _searchQuery = '';

  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadUsers();
    _startAutoRefresh();
  }

  void _startAutoRefresh() {
    // Refresh every 30 seconds for real-time updates (reduced frequency for better performance)
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (mounted) {
        _loadUsers(silent: true);
      }
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadUsers({bool silent = false}) async {
    setState(() {
      if (!silent) {
        _loading = true;
      }
      _error = null;
    });

    try {
      final users = await _api.getAllUsers().timeout(
        const Duration(seconds: 8),
        onTimeout: () => throw TimeoutException('Users loading timed out'),
      );
      setState(() {
        _users = users;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _handleUserAction(String action, Map<String, dynamic> user) async {
    final userId = user['id'];
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User ID not found'), backgroundColor: Colors.red),
      );
      return;
    }

    switch (action) {
      case 'profile':
        _showUserProfile(user);
        break;
      case 'block':
        _blockUser(user);
        break;
      case 'unblock':
        _unblockUser(user);
        break;
      default:
        // Unknown action - do nothing
        break;
    }
  }

  void _showUserProfile(Map<String, dynamic> user) {
    final name = user['full_name'] ?? user['username'] ?? 'Unknown';
    final email = user['email'] ?? 'No email';
    final phone = user['phone'] ?? user['phone_number'] ?? 'Not provided';
    final dateJoined = user['date_joined'] ?? 'Unknown';
    final isActive = user['is_active'] ?? true;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('User Profile: $name'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildProfileRow('Email', email),
              _buildProfileRow('Phone', phone),
              _buildProfileRow('Status', isActive ? 'Active' : 'Blocked'),
              _buildProfileRow('Date Joined', dateJoined.toString()),
              if (user['username'] != null) _buildProfileRow('Username', user['username']),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Future<void> _blockUser(Map<String, dynamic> user) async {
    final name = user['full_name'] ?? user['username'] ?? 'User';
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Block User'),
        content: Text('Are you sure you want to block $name?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Block'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    await _updateUserStatus(user, false);
  }

  Future<void> _unblockUser(Map<String, dynamic> user) async {
    await _updateUserStatus(user, true);
  }

  Future<void> _updateUserStatus(Map<String, dynamic> user, bool isActive) async {
    final userId = user['id'];
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User ID not found'), backgroundColor: Colors.red),
      );
      return;
    }

    if (!context.mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final (success, errorMessage) = await _api.updateUserStatus(
        userId: userId is int ? userId : int.tryParse(userId.toString()) ?? 0,
        isActive: isActive,
      );

      if (!context.mounted) return;
      Navigator.pop(context); // Close loading

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('User ${isActive ? "unblocked" : "blocked"} successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        _loadUsers(); // Refresh the list
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update user: ${errorMessage ?? "Unknown error"}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!context.mounted) return;
      Navigator.pop(context); // Close loading
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  List<Map<String, dynamic>> get _filteredUsers {
    if (_searchQuery.isEmpty) return _users;
    final query = _searchQuery.toLowerCase();
    return _users.where((user) {
      final name = (user['full_name'] ?? user['username'] ?? '').toString().toLowerCase();
      final email = (user['email'] ?? '').toString().toLowerCase();
      return name.contains(query) || email.contains(query);
    }).toList();
  }

  String _getUserStatus(Map<String, dynamic> user) {
    final isActive = user['is_active'] ?? true;
    final dateJoined = user['date_joined'];
    if (!isActive) return 'Inactive';
    if (dateJoined != null) {
      // Calculate days since joined
      try {
        final joined = DateTime.parse(dateJoined);
        final days = DateTime.now().difference(joined).inDays;
        return 'Active • Joined $days days ago';
      } catch (_) {
        return 'Active';
      }
    }
    return 'Active';
  }

  @override
  Widget build(BuildContext context) {
    bool isBlocked(user) => !(user['is_active'] ?? true);
    
    return BaseScaffold(
      title: 'User Management',
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16.0),
          child: FilledButton.icon(
            onPressed: _loadUsers,
            icon: const Icon(Icons.refresh),
            label: const Text("Refresh"),
          ),
        ),
      ],
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search users...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
            ),
          ),
          if (_loading)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else if (_error != null)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Error: $_error', style: const TextStyle(color: Colors.red), textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _loadUsers,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          else
            Expanded(
              child: _filteredUsers.isEmpty
                  ? const Center(child: Text('No users found'))
                  : ResponsiveListView(
                      itemCount: _filteredUsers.length,
                      itemBuilder: (context, index) {
                        final user = _filteredUsers[index];
                        final name = user['full_name'] ?? user['username'] ?? 'Unknown';
                        final email = user['email'] ?? 'No email';
                        final status = _getUserStatus(user);
                        final blocked = isBlocked(user);
                        return Card(
                          child: Center(
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: blocked ? Colors.red.shade50 : Colors.blue.shade50,
                                child: Icon(
                                  blocked ? Icons.block : Icons.person_outlined,
                                  color: blocked ? Colors.red : Colors.blue,
                                ),
                              ),
                              title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
                              subtitle: Text('$email\n$status', maxLines: 2, overflow: TextOverflow.ellipsis),
                              isThreeLine: true,
                              trailing: PopupMenuButton<String>(
                                itemBuilder: (context) => [
                                  const PopupMenuItem(value: 'profile', child: Text('Profile')),
                                  PopupMenuItem(
                                    value: blocked ? 'unblock' : 'block',
                                    child: Text(blocked ? 'Unblock' : 'Block'),
                                  ),
                                ],
                                onSelected: (value) => _handleUserAction(value, user),
                              ),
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
}

class CounsellorManagementScreen extends StatefulWidget {
  const CounsellorManagementScreen({super.key});

  @override
  State<CounsellorManagementScreen> createState() => _CounsellorManagementScreenState();
}

class _CounsellorManagementScreenState extends State<CounsellorManagementScreen> {
  final ApiClient _api = ApiClient();
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _counsellors = [];
  final TextEditingController _searchController = TextEditingController();

  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadCounsellors();
    _startAutoRefresh();
  }

  void _startAutoRefresh() {
    // Refresh every 30 seconds for real-time updates (reduced frequency for better performance)
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (mounted) {
        _loadCounsellors(silent: true);
      }
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCounsellors({bool silent = false}) async {
    setState(() {
      if (!silent) {
        _loading = true;
      }
      _error = null;
    });

    try {
      final counsellors = await _api.getAllCounsellors().timeout(
        const Duration(seconds: 8),
        onTimeout: () => throw TimeoutException('Counsellors loading timed out'),
      );
      setState(() {
        _counsellors = counsellors;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _handleCounsellorAction(String action, Map<String, dynamic> counsellor) async {
    // Use counsellor['id'] which is the CounsellorProfile.id or CounsellorSignup.id
    // This is what the backend expects, not user['id']
    final counsellorId = counsellor['id'];
    if (counsellorId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Counsellor ID not found'), backgroundColor: Colors.red),
      );
      return;
    }

    switch (action) {
      case 'profile':
        _showCounsellorProfile(counsellor);
        break;
      case 'edit':
        _editCounsellor(counsellor);
        break;
      case 'verify':
        _verifyCounsellor(counsellor, true);
        break;
      case 'unverify':
        _verifyCounsellor(counsellor, false);
        break;
      case 'activate':
        _activateCounsellor(counsellor, true);
        break;
      case 'deactivate':
        _activateCounsellor(counsellor, false);
        break;
      case 'block':
        _blockCounsellor(counsellor);
        break;
      case 'unblock':
        _unblockCounsellor(counsellor);
        break;
      case 'suspend':
        _suspendCounsellor(counsellor);
        break;
      case 'reactivate':
        _reactivateCounsellor(counsellor);
        break;
      case 'delete':
        _deleteCounsellor(counsellor);
        break;
    }
  }

  void _showCounsellorProfile(Map<String, dynamic> counsellor) {
    final user = counsellor['user'] ?? {};
    final name = user['full_name'] ?? user['username'] ?? 'Unknown';
    final username = user['username'] ?? 'Not provided';
    final email = user['email'] ?? 'No email';
    final phone = user['phone'] ?? user['phone_number'] ?? 'Not provided';
    final spec = counsellor['specialization'] ?? 'Not specified';
    final experience = counsellor['experience_years'] ?? 'Not specified';
    final bio = counsellor['bio'] ?? 'Not provided';
    final isVerified = counsellor['is_verified'] ?? false;
    final isAvailable = counsellor['is_available'] ?? false;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Counsellor Profile: $name'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildProfileRow('Username', username),
              _buildProfileRow('Email', email),
              _buildProfileRow('Phone', phone),
              _buildProfileRow('Specialization', spec),
              _buildProfileRow('Experience', '$experience years'),
              _buildProfileRow('Status', isAvailable ? 'Active' : 'Inactive'),
              _buildProfileRow('Verification', isVerified ? 'Verified' : 'Pending'),
              _buildProfileRow('Bio', bio),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Future<void> _editCounsellor(Map<String, dynamic> counsellor) async {
    final user = counsellor['user'] ?? {};
    final formKey = GlobalKey<FormState>();
    final specializationController = TextEditingController(text: counsellor['specialization']?.toString() ?? '');
    final experienceController = TextEditingController(text: (counsellor['experience_years'] ?? '').toString());
    final bioController = TextEditingController(text: counsellor['bio']?.toString() ?? '');

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Edit Counsellor: ${user['full_name'] ?? user['username'] ?? 'Unknown'}'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: specializationController,
                  decoration: const InputDecoration(labelText: 'Specialization', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: experienceController,
                  decoration: const InputDecoration(labelText: 'Experience (years)', border: OutlineInputBorder()),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: bioController,
                  decoration: const InputDecoration(labelText: 'Bio', border: OutlineInputBorder()),
                  maxLines: 3,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                Navigator.pop(context);
                
                // Capture the current context before showing loading dialog
                final scaffoldContext = this.context;
                if (!scaffoldContext.mounted) return;
                
                // Show loading dialog
                showDialog(
                  context: scaffoldContext,
                  barrierDismissible: false,
                  builder: (dialogContext) => const Center(child: CircularProgressIndicator()),
                );

                try {
                  final experienceYears = experienceController.text.isNotEmpty 
                      ? int.tryParse(experienceController.text) 
                      : null;

                  await _api.adminUpdateCounsellorProfile(
                    counsellorId: counsellor['id'],
                    specialization: specializationController.text.trim().isNotEmpty 
                        ? specializationController.text.trim() 
                        : null,
                    experienceYears: experienceYears,
                    bio: bioController.text.trim().isNotEmpty ? bioController.text.trim() : null,
                  );

                  if (!scaffoldContext.mounted) return;
                  Navigator.of(scaffoldContext).pop(); // Close loading dialog

                  ScaffoldMessenger.of(scaffoldContext).showSnackBar(
                    const SnackBar(content: Text('Counsellor updated successfully!'), backgroundColor: Colors.green),
                  );
                  _loadCounsellors();
                } catch (e) {
                  if (!scaffoldContext.mounted) return;
                  Navigator.of(scaffoldContext).pop(); // Close loading dialog
                  ScaffoldMessenger.of(scaffoldContext).showSnackBar(
                    SnackBar(content: Text('Error: ${e.toString()}'), backgroundColor: Colors.red),
                  );
                } finally {
                  specializationController.dispose();
                  experienceController.dispose();
                  bioController.dispose();
                }
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _verifyCounsellor(Map<String, dynamic> counsellor, bool isVerified) async {
    final user = counsellor['user'] ?? {};
    final name = user['full_name'] ?? user['username'] ?? 'Counsellor';
    final action = isVerified ? 'verify' : 'unverify';
    
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isVerified ? 'Verify Counsellor' : 'Unverify Counsellor'),
        content: Text('Are you sure you want to $action $name?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(isVerified ? 'Verify' : 'Unverify'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    await _updateCounsellorStatus(counsellor, isVerified: isVerified);
  }

  Future<void> _activateCounsellor(Map<String, dynamic> counsellor, bool isAvailable) async {
    final user = counsellor['user'] ?? {};
    final name = user['full_name'] ?? user['username'] ?? 'Counsellor';
    final action = isAvailable ? 'activate' : 'deactivate';
    
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isAvailable ? 'Activate Counsellor' : 'Deactivate Counsellor'),
        content: Text('Are you sure you want to $action $name?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: isAvailable 
                ? null 
                : FilledButton.styleFrom(backgroundColor: Colors.orange),
            child: Text(isAvailable ? 'Activate' : 'Deactivate'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    await _updateCounsellorStatus(counsellor, isAvailable: isAvailable);
  }

  Future<void> _blockCounsellor(Map<String, dynamic> counsellor) async {
    final user = counsellor['user'] ?? {};
    final name = user['full_name'] ?? user['username'] ?? 'Counsellor';
    // Use counsellor['id'] which is the CounsellorProfile.id or CounsellorSignup.id
    final counsellorId = counsellor['id'];
    
    if (counsellorId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Counsellor ID not found'), backgroundColor: Colors.red),
      );
      return;
    }
    
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Block Counsellor'),
        content: Text(
          'Are you sure you want to block $name?\n\n'
          'This will prevent them from logging in to the counsellor app. '
          'The account will be blocked but can be unblocked later.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Block'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    if (!context.mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final id = counsellorId is int ? counsellorId : int.tryParse(counsellorId.toString()) ?? 0;
      if (id == 0) {
        throw Exception('Invalid counsellor ID');
      }
      final (success, errorMessage) = await _api.updateCounsellorStatus(
        counsellorId: id,
        accountStatus: 'blocked',
      );

      if (!context.mounted) return;
      Navigator.pop(context); // Close loading

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Counsellor blocked successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        _loadCounsellors(); // Refresh the list
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to block counsellor: ${errorMessage ?? "Unknown error"}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!context.mounted) return;
      Navigator.pop(context); // Close loading
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _unblockCounsellor(Map<String, dynamic> counsellor) async {
    final user = counsellor['user'] ?? {};
    final name = user['full_name'] ?? user['username'] ?? 'Counsellor';
    // Use counsellor['id'] which is the CounsellorProfile.id or CounsellorSignup.id
    final counsellorId = counsellor['id'];
    
    if (counsellorId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Counsellor ID not found'), backgroundColor: Colors.red),
      );
      return;
    }
    
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Unblock Counsellor'),
        content: Text('Are you sure you want to unblock $name?\n\nThey will be able to log in again.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Unblock'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    if (!context.mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final id = counsellorId is int ? counsellorId : int.tryParse(counsellorId.toString()) ?? 0;
      if (id == 0) {
        throw Exception('Invalid counsellor ID');
      }
      final (success, errorMessage) = await _api.updateCounsellorStatus(
        counsellorId: id,
        accountStatus: 'active',
      );

      if (!context.mounted) return;
      Navigator.pop(context); // Close loading

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Counsellor unblocked successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        _loadCounsellors(); // Refresh the list
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to unblock counsellor: ${errorMessage ?? "Unknown error"}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!context.mounted) return;
      Navigator.pop(context); // Close loading
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _suspendCounsellor(Map<String, dynamic> counsellor) async {
    final user = counsellor['user'] ?? {};
    final name = user['full_name'] ?? user['username'] ?? 'Counsellor';
    // Use counsellor['id'] which is the CounsellorProfile.id or CounsellorSignup.id
    final counsellorId = counsellor['id'];
    
    if (counsellorId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Counsellor ID not found'), backgroundColor: Colors.red),
      );
      return;
    }
    
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Suspend Counsellor'),
        content: Text(
          'Are you sure you want to suspend $name?\n\n'
          'This will prevent them from logging in to the counsellor app. '
          'The account will be suspended but can be reactivated later.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text('Suspend'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    if (!context.mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final id = counsellorId is int ? counsellorId : int.tryParse(counsellorId.toString()) ?? 0;
      if (id == 0) {
        throw Exception('Invalid counsellor ID');
      }
      final (success, errorMessage) = await _api.updateCounsellorStatus(
        counsellorId: id,
        accountStatus: 'suspended',
      );

      if (!context.mounted) return;
      Navigator.pop(context); // Close loading

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Counsellor suspended successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        _loadCounsellors(); // Refresh the list
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to suspend counsellor: ${errorMessage ?? "Unknown error"}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!context.mounted) return;
      Navigator.pop(context); // Close loading
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _reactivateCounsellor(Map<String, dynamic> counsellor) async {
    final user = counsellor['user'] ?? {};
    final name = user['full_name'] ?? user['username'] ?? 'Counsellor';
    // Use counsellor['id'] which is the CounsellorProfile.id or CounsellorSignup.id
    final counsellorId = counsellor['id'];
    
    if (counsellorId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Counsellor ID not found'), backgroundColor: Colors.red),
      );
      return;
    }
    
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reactivate Counsellor'),
        content: Text(
          'Are you sure you want to reactivate $name?\n\n'
          'This will restore their access to the counsellor app and allow them to log in again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.green),
            child: const Text('Reactivate'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    if (!context.mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final id = counsellorId is int ? counsellorId : int.tryParse(counsellorId.toString()) ?? 0;
      if (id == 0) {
        throw Exception('Invalid counsellor ID');
      }
      final (success, errorMessage) = await _api.updateCounsellorStatus(
        counsellorId: id,
        accountStatus: 'active',
      );

      if (!context.mounted) return;
      Navigator.pop(context); // Close loading

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Counsellor reactivated successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        _loadCounsellors(); // Refresh the list
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to reactivate counsellor: ${errorMessage ?? "Unknown error"}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!context.mounted) return;
      Navigator.pop(context); // Close loading
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _deleteCounsellor(Map<String, dynamic> counsellor) async {
    final user = counsellor['user'] ?? {};
    final name = user['full_name'] ?? user['username'] ?? 'Counsellor';
    final userId = user['id'] ?? counsellor['id'];
    
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Counsellor ID not found'), backgroundColor: Colors.red),
      );
      return;
    }
    
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Counsellor'),
        content: Text(
          'Are you sure you want to delete $name?\n\n'
          'This will deactivate the account and prevent them from accessing the counsellor app. '
          'The account will be marked as inactive but not permanently deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    if (!context.mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final id = userId is int ? userId : int.tryParse(userId.toString()) ?? 0;
      final (success, errorMessage) = await _api.deleteCounsellor(counsellorId: id);

      if (!context.mounted) return;
      Navigator.pop(context); // Close loading

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Counsellor deleted (deactivated) successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        _loadCounsellors(); // Refresh the list
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to delete counsellor: ${errorMessage ?? "Unknown error"}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!context.mounted) return;
      Navigator.pop(context); // Close loading
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _updateCounsellorStatus(
    Map<String, dynamic> counsellor, {
    bool? isVerified,
    bool? isAvailable,
  }) async {
    final user = counsellor['user'] ?? {};
    // Try to get signup ID first (for counsellor signups), then fall back to user ID
    final counsellorId = counsellor['id'] ?? user['id'];
    if (counsellorId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Counsellor ID not found'), backgroundColor: Colors.red),
      );
      return;
    }

    if (!context.mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final id = counsellorId is int ? counsellorId : int.tryParse(counsellorId.toString()) ?? 0;
      final (success, errorMessage) = await _api.updateCounsellorStatus(
        counsellorId: id,
        isVerified: isVerified,
        isAvailable: isAvailable,
      );

      if (!context.mounted) return;
      Navigator.pop(context); // Close loading

      if (success) {
        final action = isVerified != null 
            ? (isVerified ? 'verified' : 'unverified')
            : (isAvailable == true ? 'activated' : 'deactivated');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Counsellor $action successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        _loadCounsellors(); // Refresh the list
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update counsellor: ${errorMessage ?? "Unknown error"}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!context.mounted) return;
      Navigator.pop(context); // Close loading
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _addCounsellor() async {
    await showDialog(
      context: context,
      builder: (context) => _AddCounsellorDialog(
        onSuccess: () {
          _loadCounsellors();
        },
      ),
    );
  }

  String _getCounsellorStatus(Map<String, dynamic> counsellor) {
    final isAvailable = counsellor['is_available'] ?? false;
    final isVerified = counsellor['is_verified'] ?? false;
    if (!isVerified) return 'Pending Verification';
    if (!isAvailable) return 'Inactive';
    return 'Active';
  }

  String _getAccountStatusText(String accountStatus) {
    switch (accountStatus.toLowerCase()) {
      case 'blocked':
        return 'Blocked';
      case 'suspended':
        return 'Suspended';
      case 'active':
      default:
        // For active accounts, show availability status
        return 'Active';
    }
  }

  List<Map<String, dynamic>> _getFilteredCounsellors() {
    if (_searchController.text.isEmpty) {
      return _counsellors;
    }
    final query = _searchController.text.toLowerCase();
    return _counsellors.where((c) {
      final user = c['user'] ?? {};
      final name = (user['full_name'] ?? user['username'] ?? '').toString().toLowerCase();
      final spec = (c['specialization'] ?? '').toString().toLowerCase();
      final email = (user['email'] ?? '').toString().toLowerCase();
      return name.contains(query) || spec.contains(query) || email.contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filteredCounsellors = _getFilteredCounsellors();
    
    return BaseScaffold(
      title: 'Counsellors',
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 8.0),
          child: FilledButton.icon(
            onPressed: _addCounsellor,
            icon: const Icon(Icons.add),
            label: const Text("Add"),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 16.0),
          child: FilledButton.icon(
            onPressed: _loadCounsellors,
            icon: const Icon(Icons.refresh),
            label: const Text("Refresh"),
          ),
        )
      ],
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search counsellors...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('Error: $_error', style: const TextStyle(color: Colors.red), textAlign: TextAlign.center),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: _loadCounsellors,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    : filteredCounsellors.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.psychology_outlined, size: 64, color: Colors.grey.shade400),
                                const SizedBox(height: 16),
                                Text(
                                  _counsellors.isEmpty 
                                      ? 'No counsellors found. Click "Add" to create one.'
                                      : 'No counsellors match your search.',
                                  style: TextStyle(color: Colors.grey.shade600),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          )
                        : ResponsiveListView(
                            itemCount: filteredCounsellors.length,
                            itemBuilder: (context, index) {
                              final c = filteredCounsellors[index];
                              final user = c['user'] ?? {};
                              final name = user['full_name'] ?? user['username'] ?? 'Unknown';
                              final spec = c['specialization'] ?? 'Not specified';
                              final email = user['email'] ?? '';
                              final accountStatus = (c['account_status'] ?? 'active').toString();
                              
                              // Determine icon and color based on account status
                              IconData statusIcon;
                              Color statusColor;
                              Color backgroundColor;
                              if (accountStatus == 'blocked') {
                                statusIcon = Icons.block;
                                statusColor = Colors.red;
                                backgroundColor = Colors.red.shade50;
                              } else if (accountStatus == 'suspended') {
                                statusIcon = Icons.pause_circle;
                                statusColor = Colors.orange;
                                backgroundColor = Colors.orange.shade50;
                              } else {
                                statusIcon = Icons.psychology;
                                statusColor = Colors.teal;
                                backgroundColor = Colors.teal.shade50;
                              }
                              
                              return Card(
                                child: Center(
                                  child: ListTile(
                                    leading: Stack(
                                      children: [
                                        CircleAvatar(
                                          backgroundColor: backgroundColor,
                                          child: Icon(statusIcon, color: statusColor),
                                        ),
                                        if (accountStatus != 'active')
                                          Positioned(
                                            right: 0,
                                            top: 0,
                                            child: Container(
                                              padding: const EdgeInsets.all(2),
                                              decoration: BoxDecoration(
                                                color: statusColor,
                                                shape: BoxShape.circle,
                                              ),
                                              child: Icon(
                                                accountStatus == 'blocked' 
                                                    ? Icons.block 
                                                    : Icons.pause_circle,
                                                color: Colors.white,
                                                size: 12,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    title: Text(name),
                                    subtitle: Text('$spec\n$email\n${_getAccountStatusText(accountStatus)}'),
                                    isThreeLine: true,
                                    trailing: PopupMenuButton<String>(
                                      itemBuilder: (context) {
                                        final accountStatus = (c['account_status'] ?? 'active').toString().toLowerCase();
                                        final menuItems = <PopupMenuEntry<String>>[
                                          const PopupMenuItem(value: 'profile', child: Text('View Profile')),
                                          const PopupMenuItem(value: 'edit', child: Text('Edit')),
                                          const PopupMenuDivider(),
                                        ];
                                        
                                        // Block/Unblock options
                                        if (accountStatus == 'blocked') {
                                          menuItems.add(
                                            const PopupMenuItem(
                                              value: 'unblock',
                                              child: Text('Unblock', style: TextStyle(color: Colors.green)),
                                            ),
                                          );
                                        } else {
                                          // Only show Block if not blocked
                                          menuItems.add(
                                            const PopupMenuItem(
                                              value: 'block',
                                              child: Text('Block', style: TextStyle(color: Colors.red)),
                                            ),
                                          );
                                        }
                                        
                                        // Suspend/Reactivate options
                                        if (accountStatus == 'suspended') {
                                          menuItems.add(
                                            const PopupMenuItem(
                                              value: 'reactivate',
                                              child: Text('Reactivate', style: TextStyle(color: Colors.green)),
                                            ),
                                          );
                                        } else {
                                          // Only show Suspend if not suspended
                                          menuItems.add(
                                            const PopupMenuItem(
                                              value: 'suspend',
                                              child: Text('Suspend', style: TextStyle(color: Colors.orange)),
                                            ),
                                          );
                                        }
                                        
                                        return menuItems;
                                      },
                                      onSelected: (value) => _handleCounsellorAction(value, c),
                                    ),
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
}

class _AddCounsellorDialog extends StatefulWidget {
  final VoidCallback onSuccess;

  const _AddCounsellorDialog({required this.onSuccess});

  @override
  State<_AddCounsellorDialog> createState() => _AddCounsellorDialogState();
}

class _AddCounsellorDialogState extends State<_AddCounsellorDialog> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _specializationController = TextEditingController();
  final _experienceController = TextEditingController();
  final _bioController = TextEditingController();
  final _api = ApiClient();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _fullNameController.dispose();
    _phoneController.dispose();
    _specializationController.dispose();
    _experienceController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      final experienceYears = _experienceController.text.isNotEmpty 
          ? int.tryParse(_experienceController.text) 
          : null;

      final (success, errorMessage) = await _api.registerCounsellor(
        username: _usernameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
        fullName: _fullNameController.text.trim().isNotEmpty ? _fullNameController.text.trim() : null,
        phone: _phoneController.text.trim().isNotEmpty ? _phoneController.text.trim() : null,
        specialization: _specializationController.text.trim().isNotEmpty ? _specializationController.text.trim() : null,
        experienceYears: experienceYears,
        bio: _bioController.text.trim().isNotEmpty ? _bioController.text.trim() : null,
      );

      if (!mounted) return;

      if (success) {
        Navigator.pop(context); // Close dialog
        widget.onSuccess(); // Reload counsellors list
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Counsellor added successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to add counsellor: ${errorMessage ?? "Unknown error"}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Row(
          children: [
            Icon(Icons.person_add, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 12),
            const Text(
              'Add New Counsellor',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        contentPadding: const EdgeInsets.fromLTRB(24.0, 16.0, 24.0, 8.0),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 600, maxWidth: 500),
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Required Fields Section
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Text(
                      'Required Information',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                  TextFormField(
                    controller: _usernameController,
                    decoration: InputDecoration(
                      labelText: 'Username *',
                      hintText: 'Letters, numbers, and underscores only',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2),
                      ),
                      filled: true,
                      fillColor: Colors.grey.shade50,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      floatingLabelBehavior: FloatingLabelBehavior.auto,
                    ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Username is required';
                    }
                    final username = value.trim().toLowerCase();
                    if (username.length < 3) {
                      return 'Username must be at least 3 characters long.';
                    }
                    if (username.length > 150) {
                      return 'Username is too long. Maximum 150 characters allowed.';
                    }
                    if (!RegExp(r'^[a-z0-9_]+$').hasMatch(username)) {
                      return 'Username can only contain lowercase letters, numbers, and underscores (_).';
                    }
                    return null;
                  },
                ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _emailController,
                    decoration: InputDecoration(
                      labelText: 'Email *',
                      hintText: 'user@example.com',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2),
                      ),
                      filled: true,
                      fillColor: Colors.grey.shade50,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      floatingLabelBehavior: FloatingLabelBehavior.auto,
                    ),
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Email is required';
                    }
                    final email = value.trim().toLowerCase();
                    if (!RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$').hasMatch(email)) {
                      return 'Please enter a valid email address (e.g., user@example.com)';
                    }
                    return null;
                  },
                ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _passwordController,
                    decoration: InputDecoration(
                      labelText: 'Password *',
                      hintText: 'At least 6 characters',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2),
                      ),
                      filled: true,
                      fillColor: Colors.grey.shade50,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      floatingLabelBehavior: FloatingLabelBehavior.auto,
                    ),
                  obscureText: true,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Password is required';
                    }
                    if (value.length < 6) {
                      return 'Password must be at least 6 characters long.';
                    }
                    if (value.length > 128) {
                      return 'Password is too long. Maximum 128 characters allowed.';
                    }
                    return null;
                  },
                ),
                  const SizedBox(height: 24),
                  // Optional Information Section
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Text(
                      'Optional Information',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ),
                  TextFormField(
                    controller: _fullNameController,
                    decoration: InputDecoration(
                      labelText: 'Full Name',
                      hintText: 'Only letters and spaces allowed',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2),
                      ),
                      filled: true,
                      fillColor: Colors.grey.shade50,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      floatingLabelBehavior: FloatingLabelBehavior.auto,
                    ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z\s]')),
                  ],
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return null; // Full name is optional
                    }
                    final cleaned = value.trim();
                    if (cleaned.length < 2) {
                      return 'Full name must be at least 2 characters long.';
                    }
                    if (cleaned.length > 200) {
                      return 'Full name is too long. Maximum 200 characters allowed.';
                    }
                    // Only letters and spaces allowed
                    if (!RegExp(r'^[a-zA-Z\s]+$').hasMatch(cleaned)) {
                      return 'Full name can only contain letters and spaces.';
                    }
                    return null;
                  },
                ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _phoneController,
                    decoration: InputDecoration(
                      labelText: 'Phone',
                      hintText: 'Enter 10 digits (e.g., 1234567890)',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2),
                      ),
                      filled: true,
                      fillColor: Colors.grey.shade50,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      floatingLabelBehavior: FloatingLabelBehavior.auto,
                    ),
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return null; // Phone is optional
                    }
                    // Only digits allowed
                    if (!RegExp(r'^\d+$').hasMatch(value)) {
                      return 'Phone number can only contain numbers.';
                    }
                    if (value.length != 10) {
                      return 'Phone number must be exactly 10 digits.';
                    }
                    return null;
                  },
                ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _specializationController,
                    decoration: InputDecoration(
                      labelText: 'Specialization',
                      hintText: 'Only letters allowed (e.g., MentalHealth)',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2),
                      ),
                      filled: true,
                      fillColor: Colors.grey.shade50,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      floatingLabelBehavior: FloatingLabelBehavior.auto,
                    ),
                  maxLength: 200,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z]')),
                  ],
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return null; // Specialization is optional
                    }
                    if (value.length > 200) {
                      return 'Specialization is too long. Maximum 200 characters allowed.';
                    }
                    // Only letters allowed
                    if (!RegExp(r'^[a-zA-Z]+$').hasMatch(value)) {
                      return 'Specialization can only contain letters (alphabets).';
                    }
                    return null;
                  },
                ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _experienceController,
                    decoration: InputDecoration(
                      labelText: 'Experience (years)',
                      hintText: 'Enter number of years (0-99)',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2),
                      ),
                      filled: true,
                      fillColor: Colors.grey.shade50,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      floatingLabelBehavior: FloatingLabelBehavior.auto,
                    ),
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(2),
                  ],
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return null; // Experience is optional
                    }
                    final years = int.tryParse(value);
                    if (years == null) {
                      return 'Please enter a valid number.';
                    }
                    if (years < 0) {
                      return 'Experience years cannot be negative.';
                    }
                    if (years > 99) {
                      return 'Experience years cannot exceed 99. Please enter a value between 0-99.';
                    }
                    if (value.length > 2) {
                      return 'Experience years must be 2 digits or less (0-99).';
                    }
                    return null;
                  },
                ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _bioController,
                    decoration: InputDecoration(
                      labelText: 'Bio',
                      hintText: 'Brief description (max 2000 characters)',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2),
                      ),
                      filled: true,
                      fillColor: Colors.grey.shade50,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      alignLabelWithHint: true,
                      floatingLabelBehavior: FloatingLabelBehavior.auto,
                    ),
                    maxLines: 3,
                    minLines: 3,
                  maxLength: 2000,
                  validator: (value) {
                    if (value != null && value.length > 2000) {
                      return 'Bio is too long. Maximum 2000 characters allowed.';
                    }
                    return null;
                  },
                ),
                ],
              ),
            ),
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(24.0, 8.0, 24.0, 16.0),
        actions: [
          TextButton(
            onPressed: _isSubmitting ? null : () => Navigator.pop(context),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: const Text('Cancel'),
          ),
          const SizedBox(width: 8),
          FilledButton(
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: _isSubmitting ? null : _submitForm,
            child: _isSubmitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Add'),
          ),
        ],
      );
  }
}

class DoctorManagementScreen extends StatefulWidget {
  const DoctorManagementScreen({super.key});

  @override
  State<DoctorManagementScreen> createState() => _DoctorManagementScreenState();
}

class _DoctorManagementScreenState extends State<DoctorManagementScreen> {
  final ApiClient _api = ApiClient();
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _doctors = [];
  final TextEditingController _searchController = TextEditingController();

  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadDoctors();
    _startAutoRefresh();
  }

  void _startAutoRefresh() {
    // Auto-refresh every 30 seconds for real-time status updates (reduced frequency for better performance)
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (mounted) {
        _loadDoctors(silent: true);
      }
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadDoctors({bool silent = false}) async {
    setState(() {
      if (!silent) {
        _loading = true;
      }
      _error = null;
    });

    try {
      final doctors = await _api.getAllDoctors().timeout(
        const Duration(seconds: 8),
        onTimeout: () => throw TimeoutException('Doctors loading timed out'),
      );
      setState(() {
        _doctors = doctors;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _handleDoctorAction(String action, Map<String, dynamic> doctor) async {
    final doctorId = doctor['id'];
    if (doctorId == null || doctorId == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Doctor ID not found'), backgroundColor: Colors.red),
      );
      return;
    }

    switch (action) {
      case 'profile':
        _showDoctorProfile(doctor);
        break;
      case 'edit':
        _editDoctor(doctor);
        break;
      case 'block':
        _blockDoctor(doctor);
        break;
      case 'unblock':
        _unblockDoctor(doctor);
        break;
      case 'suspend':
        _suspendDoctor(doctor);
        break;
      case 'reactivate':
        _reactivateDoctor(doctor);
        break;
    }
  }

  void _showDoctorProfile(Map<String, dynamic> doctor) {
    final user = doctor['user'] ?? {};
    final name = user['full_name'] ?? user['username'] ?? 'Unknown';
    final email = user['email'] ?? 'No email';
    final spec = doctor['specialization'] ?? 'Not specified';
    final experience = doctor['experience_years'] ?? 'Not specified';
    final license = doctor['license_number'] ?? 'Not provided';
    final bio = doctor['bio'] ?? 'Not provided';
    final isAvailable = doctor['is_available'] ?? false;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Doctor Profile: $name'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildProfileRow('Email', email),
              _buildProfileRow('Specialization', spec),
              _buildProfileRow('License Number', license),
              _buildProfileRow('Experience', '$experience years'),
              _buildProfileRow('Status', isAvailable ? 'Active' : 'Inactive'),
              _buildProfileRow('Bio', bio),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Future<void> _editDoctor(Map<String, dynamic> doctor) async {
    final user = doctor['user'] ?? {};
    final formKey = GlobalKey<FormState>();
    // Use placeholders (hintText) to show current values and leave controllers empty
  // so fields appear as placeholders rather than pre-filled values.
  final currentSpecialization = doctor['specialization']?.toString() ?? '';
  final currentExperience = (doctor['experience_years'] ?? '').toString();
  final currentLicense = doctor['license_number']?.toString() ?? '';
  final currentBio = doctor['bio']?.toString() ?? '';

  final specializationController = TextEditingController(text: '');
  final experienceController = TextEditingController(text: '');
  final licenseController = TextEditingController(text: '');
  final bioController = TextEditingController(text: '');

    // Capture the outer context before showing dialog
    final scaffoldContext = context;

    await showDialog(
      context: scaffoldContext,
      builder: (dialogContext) => AlertDialog(
        title: Text('Edit Doctor: ${user['full_name'] ?? user['username'] ?? 'Unknown'}'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: specializationController,
                  decoration: InputDecoration(
                    hintText: currentSpecialization.isNotEmpty ? currentSpecialization : 'Specialization',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: licenseController,
                  decoration: InputDecoration(
                    hintText: currentLicense.isNotEmpty ? currentLicense : 'License Number',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: experienceController,
                  decoration: InputDecoration(
                    hintText: currentExperience.isNotEmpty ? currentExperience : 'Experience (years)',
                    border: const OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: bioController,
                  decoration: InputDecoration(
                    hintText: currentBio.isNotEmpty ? currentBio : 'Bio',
                    border: const OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext);
                
                // Use captured scaffold context after closing dialog
                if (!scaffoldContext.mounted) return;
                showDialog(
                  context: scaffoldContext,
                  barrierDismissible: false,
                  builder: (loadingDialogContext) => const Center(child: CircularProgressIndicator()),
                );

                try {
                  final int? experienceYears = experienceController.text.isNotEmpty
                      ? int.tryParse(experienceController.text)
                      : null;

                  // Only send values that user entered; otherwise leave null so server keeps existing.
                  final specialization = specializationController.text.trim().isNotEmpty
                      ? specializationController.text.trim()
                      : null;
                  final license = licenseController.text.trim().isNotEmpty
                      ? licenseController.text.trim()
                      : null;
                  final bio = bioController.text.trim().isNotEmpty ? bioController.text.trim() : null;

                  final updated = await _api.updateDoctorProfile(
                    doctorId: doctor['id'] is int ? doctor['id'] : int.tryParse(doctor['id'].toString()) ?? 0,
                    specialization: specialization,
                    experienceYears: experienceYears,
                    licenseNumber: license,
                    bio: bio,
                  );

                  if (!scaffoldContext.mounted) return;
                  Navigator.pop(scaffoldContext); // close loading
                ScaffoldMessenger.of(scaffoldContext).showSnackBar(
                  const SnackBar(content: Text('Doctor updated successfully!'), backgroundColor: Colors.green),
                  );
                  _loadDoctors();
                } catch (e) {
                  if (!scaffoldContext.mounted) return;
                  Navigator.pop(scaffoldContext); // close loading
                  ScaffoldMessenger.of(scaffoldContext).showSnackBar(
                    SnackBar(content: Text('Error updating doctor: ${e.toString()}'), backgroundColor: Colors.red),
                  );
                } finally {
                  specializationController.dispose();
                  experienceController.dispose();
                  licenseController.dispose();
                  bioController.dispose();
                }
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _blockDoctor(Map<String, dynamic> doctor) async {
    final user = doctor['user'] ?? {};
    final name = user['full_name'] ?? user['username'] ?? 'Doctor';
    final doctorId = doctor['id'];
    
    if (doctorId == null || doctorId == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Doctor ID not found'), backgroundColor: Colors.red),
      );
      return;
    }
    
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Block Doctor'),
        content: Text(
          'Are you sure you want to block $name?\n\n'
          'This will prevent them from logging into the doctor app.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Block'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final (success, error) = await _api.updateDoctorStatus(
      doctorId: doctorId,
      accountStatus: 'blocked',
    );

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$name has been blocked'), backgroundColor: Colors.green),
      );
      _loadDoctors();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to block doctor: ${error ?? "Unknown error"}'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _unblockDoctor(Map<String, dynamic> doctor) async {
    final user = doctor['user'] ?? {};
    final name = user['full_name'] ?? user['username'] ?? 'Doctor';
    final doctorId = doctor['id'];
    
    if (doctorId == null || doctorId == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Doctor ID not found'), backgroundColor: Colors.red),
      );
      return;
    }
    
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Unblock Doctor'),
        content: Text('Are you sure you want to unblock $name?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.green),
            child: const Text('Unblock'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final (success, error) = await _api.updateDoctorStatus(
      doctorId: doctorId,
      accountStatus: 'active',
    );

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$name has been unblocked'), backgroundColor: Colors.green),
      );
      _loadDoctors();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to unblock doctor: ${error ?? "Unknown error"}'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _suspendDoctor(Map<String, dynamic> doctor) async {
    final user = doctor['user'] ?? {};
    final name = user['full_name'] ?? user['username'] ?? 'Doctor';
    final doctorId = doctor['id'];
    
    if (doctorId == null || doctorId == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Doctor ID not found'), backgroundColor: Colors.red),
      );
      return;
    }
    
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Suspend Doctor'),
        content: Text(
          'Are you sure you want to suspend $name?\n\n'
          'This will temporarily prevent them from logging into the doctor app.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text('Suspend'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final (success, error) = await _api.updateDoctorStatus(
      doctorId: doctorId,
      accountStatus: 'suspended',
    );

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$name has been suspended'), backgroundColor: Colors.green),
      );
      _loadDoctors();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to suspend doctor: ${error ?? "Unknown error"}'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _reactivateDoctor(Map<String, dynamic> doctor) async {
    final user = doctor['user'] ?? {};
    final name = user['full_name'] ?? user['username'] ?? 'Doctor';
    final doctorId = doctor['id'];
    
    if (doctorId == null || doctorId == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Doctor ID not found'), backgroundColor: Colors.red),
      );
      return;
    }
    
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reactivate Doctor'),
        content: Text('Are you sure you want to reactivate $name?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.green),
            child: const Text('Reactivate'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final (success, error) = await _api.updateDoctorStatus(
      doctorId: doctorId,
      accountStatus: 'active',
    );

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$name has been reactivated'), backgroundColor: Colors.green),
      );
      _loadDoctors();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to reactivate doctor: ${error ?? "Unknown error"}'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _addDoctor() async {
    await showDialog(
      context: context,
      builder: (context) => _AddDoctorDialog(
        onSuccess: () {
          _loadDoctors();
        },
      ),
    );
  }

  String _getAccountStatusText(String accountStatus) {
    switch (accountStatus.toLowerCase()) {
      case 'blocked':
        return 'Blocked';
      case 'suspended':
        return 'Suspended';
      case 'active':
      default:
        return 'Active';
    }
  }

  String _getDoctorStatus(Map<String, dynamic> doctor) {
    // Use status from backend if available (includes online/busy/in_session)
    final status = doctor['status'] as String?;
    if (status != null) {
      switch (status.toLowerCase()) {
        case 'online':
          return 'Online';
        case 'busy':
          return 'Busy';
        case 'in_session':
          return 'In Session';
        case 'offline':
          return 'Offline';
      }
    }
    // Check is_online field directly from backend
    final isOnline = doctor['is_online'] as bool?;
    if (isOnline == true) {
      return 'Online';
    }
    // Fallback to is_available
    final isAvailable = doctor['is_available'] ?? false;
    if (!isAvailable) return 'Inactive';
    return 'Offline';
  }
  
  Color _getDoctorStatusColor(Map<String, dynamic> doctor) {
    final status = doctor['status'] as String?;
    if (status != null) {
      switch (status.toLowerCase()) {
        case 'online':
          return Colors.green;
        case 'busy':
          return Colors.orange;
        case 'in_session':
          return Colors.purple;
        case 'offline':
          return Colors.grey;
      }
    }
    // Check is_online field directly from backend
    final isOnline = doctor['is_online'] as bool?;
    if (isOnline == true) {
      return Colors.green;
    }
    final isAvailable = doctor['is_available'] ?? false;
    return isAvailable ? Colors.grey : Colors.grey;
  }

  List<Map<String, dynamic>> _getFilteredDoctors() {
    if (_searchController.text.isEmpty) {
      return _doctors;
    }
    final query = _searchController.text.toLowerCase();
    return _doctors.where((d) {
      final user = d['user'] ?? {};
      final name = (user['full_name'] ?? user['username'] ?? '').toString().toLowerCase();
      final spec = (d['specialization'] ?? '').toString().toLowerCase();
      final email = (user['email'] ?? '').toString().toLowerCase();
      final license = (d['license_number'] ?? '').toString().toLowerCase();
      return name.contains(query) || spec.contains(query) || email.contains(query) || license.contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filteredDoctors = _getFilteredDoctors();
    
    return BaseScaffold(
      title: 'Doctors',
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 8.0),
          child: FilledButton.icon(
            onPressed: _addDoctor,
            icon: const Icon(Icons.add),
            label: const Text("Add"),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 16.0),
          child: FilledButton.icon(
            onPressed: _loadDoctors,
            icon: const Icon(Icons.refresh),
            label: const Text("Refresh"),
          ),
        )
      ],
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search doctors...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('Error: $_error', style: const TextStyle(color: Colors.red), textAlign: TextAlign.center),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: _loadDoctors,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    : filteredDoctors.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.local_hospital_outlined, size: 64, color: Colors.grey.shade400),
                                const SizedBox(height: 16),
                                Text(
                                  _doctors.isEmpty 
                                      ? 'No doctors found. Click "Add" to create one.'
                                      : 'No doctors match your search.',
                                  style: TextStyle(color: Colors.grey.shade600),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          )
                        : ResponsiveListView(
                            itemCount: filteredDoctors.length,
                            itemBuilder: (context, index) {
                              final d = filteredDoctors[index];
                              final user = d['user'] ?? {};
                              final name = user['full_name'] ?? user['username'] ?? 'Unknown';
                              final spec = d['specialization'] ?? 'Not specified';
                              final statusText = _getDoctorStatus(d);
                              final statusColor = _getDoctorStatusColor(d);
                              final email = user['email'] ?? '';
                              final license = d['license_number'] ?? '';
                              final sessionDuration = d['session_duration_formatted'] as String?;
                              final isInSession = d['status'] == 'in_session';
                              final accountStatus = (d['account_status'] ?? 'active').toString();
                              
                              // Determine icon and color based on account status
                              IconData statusIcon;
                              Color accountStatusColor;
                              Color backgroundColor;
                              if (accountStatus == 'blocked') {
                                statusIcon = Icons.block;
                                accountStatusColor = Colors.red;
                                backgroundColor = Colors.red.shade50;
                              } else if (accountStatus == 'suspended') {
                                statusIcon = Icons.pause_circle;
                                accountStatusColor = Colors.orange;
                                backgroundColor = Colors.orange.shade50;
                              } else {
                                statusIcon = Icons.local_hospital;
                                accountStatusColor = Colors.teal;
                                backgroundColor = Colors.teal.shade50;
                              }
                              
                              // Build subtitle with status and duration
                              String subtitle = '$spec';
                              if (license.isNotEmpty) {
                                subtitle += '\nLicense: $license';
                              }
                              subtitle += '\n$email';
                              subtitle += '\n${_getAccountStatusText(accountStatus)}';
                              if (isInSession && sessionDuration != null) {
                                subtitle += ' • $sessionDuration';
                              }
                              
                              return Card(
                                child: Center(
                                  child: ListTile(
                                    leading: Stack(
                                      children: [
                                        CircleAvatar(
                                          backgroundColor: backgroundColor,
                                          child: Icon(statusIcon, color: accountStatusColor),
                                        ),
                                        if (accountStatus != 'active')
                                          Positioned(
                                            right: 0,
                                            top: 0,
                                            child: Container(
                                              padding: const EdgeInsets.all(2),
                                              decoration: BoxDecoration(
                                                color: accountStatusColor,
                                                shape: BoxShape.circle,
                                              ),
                                              child: Icon(
                                                accountStatus == 'blocked' 
                                                    ? Icons.block 
                                                    : Icons.pause_circle,
                                                color: Colors.white,
                                                size: 12,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    title: Row(
                                      children: [
                                        Expanded(child: Text(name)),
                                        // Status indicator badge (online/offline/busy)
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: statusColor.withOpacity(0.1),
                                            borderRadius: BorderRadius.circular(12),
                                            border: Border.all(color: statusColor.withOpacity(0.3)),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Container(
                                                width: 8,
                                                height: 8,
                                                decoration: BoxDecoration(
                                                  color: statusColor,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                statusText,
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                  color: statusColor,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    subtitle: Text(subtitle),
                                    isThreeLine: true,
                                    trailing: PopupMenuButton<String>(
                                      itemBuilder: (context) {
                                        final accountStatus = (d['account_status'] ?? 'active').toString().toLowerCase();
                                        final menuItems = <PopupMenuEntry<String>>[
                                          const PopupMenuItem(value: 'profile', child: Text('View Profile')),
                                          const PopupMenuItem(value: 'edit', child: Text('Edit')),
                                          const PopupMenuDivider(),
                                        ];
                                        
                                        // Block/Unblock options
                                        if (accountStatus == 'blocked') {
                                          menuItems.add(
                                            const PopupMenuItem(
                                              value: 'unblock',
                                              child: Text('Unblock', style: TextStyle(color: Colors.green)),
                                            ),
                                          );
                                        } else {
                                          // Only show Block if not blocked
                                          menuItems.add(
                                            const PopupMenuItem(
                                              value: 'block',
                                              child: Text('Block', style: TextStyle(color: Colors.red)),
                                            ),
                                          );
                                        }
                                        
                                        // Suspend/Reactivate options
                                        if (accountStatus == 'suspended') {
                                          menuItems.add(
                                            const PopupMenuItem(
                                              value: 'reactivate',
                                              child: Text('Reactivate', style: TextStyle(color: Colors.green)),
                                            ),
                                          );
                                        } else if (accountStatus != 'blocked') {
                                          // Only show Suspend if not already blocked or suspended
                                          menuItems.add(
                                            const PopupMenuItem(
                                              value: 'suspend',
                                              child: Text('Suspend', style: TextStyle(color: Colors.orange)),
                                            ),
                                          );
                                        }
                                        
                                        return menuItems;
                                      },
                                      onSelected: (value) => _handleDoctorAction(value, d),
                                    ),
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
}

class _AddDoctorDialog extends StatefulWidget {
  final VoidCallback onSuccess;

  const _AddDoctorDialog({required this.onSuccess});

  @override
  State<_AddDoctorDialog> createState() => _AddDoctorDialogState();
}

class _AddDoctorDialogState extends State<_AddDoctorDialog> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _specializationController = TextEditingController();
  final _licenseController = TextEditingController();
  final _experienceController = TextEditingController();
  final _bioController = TextEditingController();
  final _api = ApiClient();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _fullNameController.dispose();
    _phoneController.dispose();
    _specializationController.dispose();
    _licenseController.dispose();
    _experienceController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      final experienceYears = _experienceController.text.isNotEmpty 
          ? int.tryParse(_experienceController.text) 
          : null;

      final (success, errorMessage) = await _api.registerDoctor(
        username: _usernameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
        fullName: _fullNameController.text.trim().isNotEmpty ? _fullNameController.text.trim() : null,
        phone: _phoneController.text.trim().isNotEmpty ? _phoneController.text.trim() : null,
        specialization: _specializationController.text.trim().isNotEmpty ? _specializationController.text.trim() : null,
        licenseNumber: _licenseController.text.trim().isNotEmpty ? _licenseController.text.trim() : null,
        experienceYears: experienceYears,
        bio: _bioController.text.trim().isNotEmpty ? _bioController.text.trim() : null,
      );

      if (!mounted) return;

      if (success) {
        Navigator.pop(context); // Close dialog
        widget.onSuccess(); // Reload doctors list
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Doctor added successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to add doctor: ${errorMessage ?? "Unknown error"}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Row(
          children: [
            Icon(Icons.local_hospital, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 12),
            const Text(
              'Add New Doctor',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Required Information
                Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Text(
                    'Required Information',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ),
                TextFormField(
                  controller: _usernameController,
                  decoration: InputDecoration(
                    labelText: 'Username *',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2),
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade50,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    floatingLabelBehavior: FloatingLabelBehavior.auto,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Username is required';
                    }
                    if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(value)) {
                      return 'Username can only contain letters, numbers, and underscores';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: 'Email *',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2),
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade50,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    floatingLabelBehavior: FloatingLabelBehavior.auto,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Email is required';
                    }
                    if (!value.contains('@') || !value.contains('.')) {
                      return 'Please enter a valid email address';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _passwordController,
                  decoration: InputDecoration(
                    labelText: 'Password *',
                    hintText: 'At least 6 characters',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2),
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade50,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    floatingLabelBehavior: FloatingLabelBehavior.auto,
                  ),
                  obscureText: true,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Password is required';
                    }
                    if (value.length < 6) {
                      return 'Password must be at least 6 characters long.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                // Optional Information Section
                Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Text(
                    'Optional Information',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ),
                TextFormField(
                  controller: _fullNameController,
                  decoration: InputDecoration(
                    labelText: 'Full Name',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2),
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade50,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    floatingLabelBehavior: FloatingLabelBehavior.auto,
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _phoneController,
                  decoration: InputDecoration(
                    labelText: 'Phone',
                    hintText: 'Only numbers allowed',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2),
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade50,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    floatingLabelBehavior: FloatingLabelBehavior.auto,
                  ),
                  keyboardType: TextInputType.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-()\s]')),
                  ],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _specializationController,
                  decoration: InputDecoration(
                    labelText: 'Specialization',
                    hintText: 'e.g., Psychiatry, General Medicine',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2),
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade50,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    floatingLabelBehavior: FloatingLabelBehavior.auto,
                  ),
                  maxLength: 200,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _licenseController,
                  decoration: InputDecoration(
                    labelText: 'License Number',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2),
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade50,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    floatingLabelBehavior: FloatingLabelBehavior.auto,
                  ),
                  maxLength: 100,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _experienceController,
                  decoration: InputDecoration(
                    labelText: 'Experience (years)',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2),
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade50,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    floatingLabelBehavior: FloatingLabelBehavior.auto,
                  ),
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _bioController,
                  decoration: InputDecoration(
                    labelText: 'Bio',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2),
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade50,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    floatingLabelBehavior: FloatingLabelBehavior.auto,
                  ),
                  maxLines: 3,
                  maxLength: 2000,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isSubmitting ? null : () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: _isSubmitting ? null : _submitForm,
            child: _isSubmitting 
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Add Doctor'),
          ),
        ],
      );
  }
}

class SessionManagementScreen extends StatefulWidget {
  const SessionManagementScreen({super.key});

  @override
  State<SessionManagementScreen> createState() => _SessionManagementScreenState();
}

class _SessionManagementScreenState extends State<SessionManagementScreen> {
  final ApiClient _api = ApiClient();
  bool _loading = true;
  bool _initialLoad = true;
  Map<String, dynamic>? _stats;

  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadData();
    _startAutoRefresh();
  }

  void _startAutoRefresh() {
    // Refresh every 30 seconds for real-time updates (reduced frequency for better performance)
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (mounted) {
        _loadData(silent: true);
      }
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadData({bool silent = false}) async {
    if (!mounted) return;
    
    setState(() {
      if (!silent || _initialLoad) {
        _loading = true;
      }
    });

    try {
      final stats = await _api.getAdminStats().timeout(
        const Duration(seconds: 8),
        onTimeout: () {
          throw TimeoutException('Request timed out after 8 seconds');
        },
      );
      
      // Debug: Print stats to verify data is being fetched
      print('=== Session Page - Stats received ===');
      print('Session Page - Stats keys: ${stats.keys}');
      print('Session Page - sessions: ${stats['sessions']}, total_sessions: ${stats['total_sessions']}, daily_sessions: ${stats['daily_sessions']}');
      final breakdown = stats['daily_sessions_breakdown'] as Map<String, dynamic>?;
      print('Session Page - daily_sessions_breakdown: $breakdown');
      if (breakdown != null) {
        print('Session Page - breakdown total: ${breakdown['total']}');
        print('Session Page - breakdown completed: ${breakdown['completed']} (type: ${breakdown['completed']?.runtimeType})');
        print('Session Page - breakdown scheduled: ${breakdown['scheduled']}');
        print('Session Page - breakdown in_progress: ${breakdown['in_progress']}');
        print('Session Page - breakdown inactive: ${breakdown['inactive']}');
        print('Session Page - breakdown pending: ${breakdown['pending']}');
        print('Session Page - breakdown missed: ${breakdown['missed']}');
        print('Session Page - breakdown cancelled: ${breakdown['cancelled']}');
        print('Session Page - breakdown queued: ${breakdown['queued']}');
      }
      print('Session Page - session_breakdown: ${stats['session_breakdown']}');
      if (stats['session_breakdown'] != null) {
        print('Session Page - chat_sessions: ${stats['session_breakdown']['chat_sessions']}');
        print('Session Page - call_sessions: ${stats['session_breakdown']['call_sessions']}');
      }
      print('=== End Session Page Stats ===');
      
      if (!mounted) return;
      
      setState(() {
        _stats = stats;
        _loading = false;
        _initialLoad = false;
      });
    } catch (e, stackTrace) {
      print('Session Page - Error loading data: $e');
      print('Session Page - Stack trace: $stackTrace');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _initialLoad = false;
        // Keep previous stats on error to avoid showing empty state
        _stats = _stats ?? {};
      });
    }
  }

  String _formatNumber(dynamic value) {
    if (value == null) return '0';
    final num = value is int ? value : (value is double ? value.toInt() : 0);
    if (num >= 1000) {
      return '${(num / 1000).toStringAsFixed(1)}k';
    }
    return num.toString();
  }

  String _formatDuration(int minutes) {
    if (minutes < 60) {
      return '${minutes}m';
    }
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    if (mins == 0) {
      return '${hours}h';
    }
    return '${hours}h ${mins}m';
  }

  Widget _buildChatSessionsCard(BuildContext context, Map<String, dynamic>? sessionBreakdown) {
    if (sessionBreakdown == null) {
      return const Card(child: Center(child: Text('No data available')));
    }
    final chatData = sessionBreakdown['chat_sessions'] as Map<String, dynamic>?;
    final total = chatData?['total'] ?? 0;
    final completed = chatData?['completed'] ?? 0;
    final active = chatData?['active'] ?? 0;
    final queued = chatData?['queued'] ?? 0;
    final totalDuration = chatData?['total_duration_minutes'] ?? 0;
    final avgDuration = chatData?['avg_duration_minutes'] ?? 0.0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.chat, color: Colors.blue, size: 24),
                const SizedBox(width: 8),
                const Text(
                  'Chat Sessions',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _formatNumber(total),
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 8),
                Text(
                  'Total',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                _buildStatusBadge('Completed', completed, Colors.green),
                if (active > 0) _buildStatusBadge('Active', active, Colors.blue),
                if (queued > 0) _buildStatusBadge('Queued', queued, Colors.orange),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 8),
            // Highlight completed chats section
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.check_circle, color: Colors.green.shade700, size: 16),
                      const SizedBox(width: 4),
                      Text(
                        'Completed Chats',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Colors.green.shade700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Count',
                              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$completed',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.green.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Total Duration',
                              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _formatDuration(totalDuration as int),
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.green.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Avg Duration',
                              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _formatDuration(avgDuration.toInt()),
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.green.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCallSessionsCard(BuildContext context, Map<String, dynamic>? sessionBreakdown) {
    if (sessionBreakdown == null) {
      return const Card(child: Center(child: Text('No data available')));
    }
    final callData = sessionBreakdown['call_sessions'] as Map<String, dynamic>?;
    final total = callData?['total'] ?? 0;
    final ended = callData?['ended'] ?? 0;
    final active = callData?['active'] ?? 0;
    final missed = callData?['missed'] ?? 0;
    final totalDuration = callData?['total_duration_minutes'] ?? 0;
    final avgDuration = callData?['avg_duration_minutes'] ?? 0.0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.phone, color: Colors.green, size: 24),
                const SizedBox(width: 8),
                const Text(
                  'Call Sessions',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              _formatNumber(total),
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                _buildStatusBadge('Ended', ended, Colors.green),
                if (active > 0) _buildStatusBadge('Active', active, Colors.blue),
                if (missed > 0) _buildStatusBadge('Missed', missed, Colors.red),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total Duration',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    Text(
                      _formatDuration(totalDuration as int),
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'Avg Duration',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    Text(
                      _formatDuration(avgDuration.toInt()),
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String label, int count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        '$label: $count',
        style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stats = _stats ?? {};
    final breakdown = stats['daily_sessions_breakdown'] as Map<String, dynamic>?;
    final sessionBreakdown = stats['session_breakdown'] as Map<String, dynamic>?;
    
    final sessionsCount = stats['sessions'] as int?;
    final totalSessions = stats['total_sessions'] as int?;
    final totalFromCounsellors = stats['total_sessions_from_all_counsellors'] as int?;
    final dailySessions = stats['daily_sessions'] as int?;
    
    // CRITICAL: Use total_sessions as the primary source (it's the source of truth from DB)
    // This ensures dashboard and menu bar sessions show the same count
    // Priority: total_sessions (from DB) > sessions > daily_sessions > breakdown total
    // Note: daily_sessions might be wrong (7), so we prioritize total_sessions (37)
    final total = totalSessions ?? sessionsCount ?? (breakdown?['total'] ?? 0);
    
    // Debug: Log which value is being used
    print('[SessionManagementScreen] Total calculation: totalSessions=$totalSessions, sessionsCount=$sessionsCount, dailySessions=$dailySessions, breakdownTotal=${breakdown?['total']}, finalTotal=$total');
    
    // CRITICAL: Parse counts properly to handle all types (int, double, String, null)
    int parseCount(dynamic value) {
      if (value == null) return 0;
      if (value is int) return value;
      if (value is double) return value.toInt();
      if (value is String) {
        final parsed = int.tryParse(value);
        return parsed ?? 0;
      }
      if (value is num) return value.toInt();
      return 0;
    }
    
    final completed = parseCount(breakdown?['completed']);
    final scheduled = parseCount(breakdown?['scheduled']);
    final inProgress = parseCount(breakdown?['in_progress']);
    final pending = parseCount(breakdown?['pending']);
    final cancelled = parseCount(breakdown?['cancelled']);
    final missed = parseCount(breakdown?['missed']);
    final inactive = parseCount(breakdown?['inactive']);
    final queued = parseCount(breakdown?['queued']);
    
    // Debug: Log parsed values
    print('=== SessionManagementScreen - Parsed values ===');
    print('Raw breakdown values: $breakdown');
    print('Parsed: completed=$completed (raw: ${breakdown?['completed']}, type: ${breakdown?['completed']?.runtimeType}), scheduled=$scheduled, inProgress=$inProgress');
    print('  pending=$pending, cancelled=$cancelled, missed=$missed, inactive=$inactive, queued=$queued');
    print('Total from breakdown: ${breakdown?['total']}, Total from stats: $total');
    print('=== End Parsed values ===');

    return BaseScaffold(
      title: 'Sessions',
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Overview Metrics',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _formatNumber(total),
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
                                      ),
                                      const SizedBox(height: 4),
                                      Wrap(
                                        spacing: 4,
                                        runSpacing: 4,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: Colors.green.shade100,
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              '✓ $completed',
                                              style: TextStyle(fontSize: 11, color: Colors.green.shade700),
                                            ),
                                          ),
                                          if (scheduled > 0)
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: Colors.orange.shade100,
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                '📅 $scheduled',
                                                style: TextStyle(fontSize: 11, color: Colors.orange.shade700),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(Icons.trending_up, color: Theme.of(context).colorScheme.primary, size: 24),
                              ],
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Sessions',
                              style: TextStyle(fontSize: 13, color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Daily Sessions Breakdown',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey),
                  ),
                  const SizedBox(height: 16),
                  if (breakdown != null)
                    ResponsiveGrid(
                      aspectRatio: 2.2,
                      children: [
                        OverviewCard(
                          title: 'Total',
                          value: '${breakdown['total'] ?? total}',
                          icon: Icons.event,
                          color: Colors.blue,
                        ),
                        OverviewCard(
                          title: 'Completed',
                          value: '${breakdown['completed'] ?? 0}',
                          icon: Icons.check_circle,
                          color: Colors.green,
                        ),
                        OverviewCard(
                          title: 'Scheduled',
                          value: '${breakdown['scheduled'] ?? 0}',
                          icon: Icons.schedule,
                          color: Colors.orange,
                        ),
                        OverviewCard(
                          title: 'In Progress',
                          value: '${breakdown['in_progress'] ?? 0}',
                          icon: Icons.play_circle,
                          color: Colors.blue,
                        ),
                        OverviewCard(
                          title: 'Missed',
                          value: '${breakdown['missed'] ?? 0}',
                          icon: Icons.cancel,
                          color: Colors.red,
                        ),
                        OverviewCard(
                          title: 'Cancelled',
                          value: '${breakdown['cancelled'] ?? 0}',
                          icon: Icons.block,
                          color: Colors.grey,
                        ),
                        OverviewCard(
                          title: 'Pending',
                          value: '${breakdown['pending'] ?? 0}',
                          icon: Icons.pending_actions,
                          color: Colors.purple,
                        ),
                        OverviewCard(
                          title: 'Daily Sessions',
                          value: '$total',
                          icon: Icons.today,
                          color: Colors.teal,
                        ),
                      ],
                    )
                  else
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32.0),
                        child: Text('No daily sessions data available'),
                      ),
                    ),
                  const SizedBox(height: 24),
                  const Text(
                    'Chat & Call Sessions',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey),
                  ),
                  const SizedBox(height: 16),
                  if (sessionBreakdown != null)
                    ResponsiveGrid(
                      aspectRatio: 2.2,
                      children: [
                        _buildChatSessionsCard(context, sessionBreakdown),
                        _buildCallSessionsCard(context, sessionBreakdown),
                      ],
                    )
                  else if (_loading)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            const CircularProgressIndicator(),
                            const SizedBox(width: 16),
                            Text(
                              'Loading chat and call session data...',
                              style: TextStyle(color: Colors.grey.shade600),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Center(
                          child: Text(
                            'No chat and call session data available',
                            style: TextStyle(color: Colors.grey.shade600),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

class FinanceReportsScreen extends StatefulWidget {
  const FinanceReportsScreen({super.key});

  @override
  State<FinanceReportsScreen> createState() => _FinanceReportsScreenState();
}

class _FinanceReportsScreenState extends State<FinanceReportsScreen> {
  final ApiClient _api = ApiClient();
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _financeData;

  @override
  void initState() {
    super.initState();
    _loadFinanceData();
  }

  Future<void> _loadFinanceData() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final financeData = await _api.getAdminFinanceReports();
      setState(() {
        _financeData = financeData;
        _loading = false;
      });
    } catch (e) {
      // If admin finance endpoint doesn't exist, calculate from sessions
      await _calculateFinanceFromSessions();
    }
  }

  Future<void> _calculateFinanceFromSessions() async {
    try {
      final sessions = await _api.getAllSessions();
      final today = DateTime.now();
      final monthStart = DateTime(today.year, today.month, 1);
      
      // Calculate revenue from sessions (assuming each session has a cost)
      double todayRevenue = 0;
      double monthRevenue = 0;
      double totalRevenue = 0;
      double counsellorRevenue = 0;
      double doctorRevenue = 0;

      for (final session in sessions) {
        final costValue = session['cost'] ?? session['price'] ?? 0.0;
        final cost = costValue is num ? costValue : (costValue is String ? double.tryParse(costValue) ?? 0.0 : 0.0);
        final revenue = cost.toDouble();
        totalRevenue += revenue;

        // Check if session is today
        try {
          final scheduledAt = session['scheduled_at'] ?? session['created_at'];
          if (scheduledAt != null) {
            final sessionDate = DateTime.parse(scheduledAt);
            if (sessionDate.year == today.year && 
                sessionDate.month == today.month && 
                sessionDate.day == today.day) {
              todayRevenue += revenue;
            }
            if (sessionDate.isAfter(monthStart)) {
              monthRevenue += revenue;
            }
          }
        } catch (_) {}

        // Check if counsellor or doctor session
        if (session['counsellor'] != null) {
          counsellorRevenue += revenue * 0.3; // 30% to counsellor
        } else if (session['doctor'] != null) {
          doctorRevenue += revenue * 0.6; // 60% to doctor
        }
      }

      setState(() {
        _financeData = {
          'today': todayRevenue,
          'month': monthRevenue,
          'lifetime': totalRevenue,
          'counsellor_revenue': counsellorRevenue,
          'doctor_revenue': doctorRevenue,
          'platform_fees': totalRevenue * 0.1,
        };
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  String _formatCurrency(dynamic value) {
    if (value == null) return '₹ 0';
    final numValue = value is num ? value.toDouble() : (value is String ? double.tryParse(value) ?? 0.0 : 0.0);
    if (numValue >= 100000) {
      return '₹ ${(numValue / 100000).toStringAsFixed(1)}L';
    } else if (numValue >= 1000) {
      return '₹ ${(numValue / 1000).toStringAsFixed(1)}k';
    }
    return '₹ ${numValue.toStringAsFixed(0)}';
  }

  @override
  Widget build(BuildContext context) {
    return BaseScaffold(
      title: 'Finance',
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Error: $_error', style: const TextStyle(color: Colors.red)),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadFinanceData,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ResponsiveGrid(
                        children: [
                          OverviewCard(
                            title: 'Today',
                            value: _formatCurrency(_financeData?['today'] ?? 0),
                            icon: Icons.today,
                            color: Colors.green,
                          ),
                          OverviewCard(
                            title: 'Month',
                            value: _formatCurrency(_financeData?['month'] ?? 0),
                            icon: Icons.calendar_month,
                            color: Colors.blue,
                          ),
                          OverviewCard(
                            title: 'Lifetime',
                            value: _formatCurrency(_financeData?['lifetime'] ?? 0),
                            icon: Icons.timeline,
                            color: Colors.purple,
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(24.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Revenue Breakdown', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                              const SizedBox(height: 16),
                              Text('• 60% Doctor Consultations: ${_formatCurrency(_financeData?['doctor_revenue'] ?? 0)}', style: const TextStyle(fontSize: 16)),
                              const SizedBox(height: 8),
                              Text('• 30% Counsellor Sessions: ${_formatCurrency(_financeData?['counsellor_revenue'] ?? 0)}', style: const TextStyle(fontSize: 16)),
                              const SizedBox(height: 8),
                              Text('• 10% Platform Fees: ${_formatCurrency(_financeData?['platform_fees'] ?? 0)}', style: const TextStyle(fontSize: 16)),
                              const SizedBox(height: 24),
                              SizedBox(
                                width: double.infinity,
                                child: FilledButton.icon(
                                  onPressed: () {},
                                  icon: const Icon(Icons.download),
                                  label: const Text('Download Full Report'),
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
}

class FlagsSafetyScreen extends StatelessWidget {
  const FlagsSafetyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final flags = [
      {'title': 'Red Flag: User 1021', 'sub': 'Abusive behavior', 'color': Colors.red},
      {'title': 'Yellow Flag: User 875', 'sub': 'Late cancels', 'color': Colors.orange},
      {'title': 'Green Flag: Riya', 'sub': 'High ratings', 'color': Colors.green},
      {'title': 'Red Flag: Chat Log', 'sub': 'Self-harm trigger', 'color': Colors.redAccent},
    ];

    return BaseScaffold(
      title: 'Safety & Flags',
      body: ResponsiveListView(
        itemCount: flags.length,
        itemBuilder: (context, index) {
          final f = flags[index];
          return Card(
            child: Center(
              child: ListTile(
                leading: Icon(Icons.flag, color: f['color'] as Color),
                title: Text(f['title'] as String),
                subtitle: Text(f['sub'] as String),
                trailing: const Icon(Icons.chevron_right),
              ),
            ),
          );
        },
      ),
    );
  }
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _pushNotifications = true;
  bool _isDarkMode = false;
  String _selectedLanguage = 'English';
  
  final List<String> _languages = ['English'];

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        _pushNotifications = prefs.getBool('push_notifications') ?? true;
        _isDarkMode = prefs.getBool('dark_mode') ?? false;
        _selectedLanguage = prefs.getString('language') ?? 'English';
      });
    } catch (e) {
      // Handle error silently
    }
  }

  Future<void> _savePushNotifications(bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('push_notifications', value);
      setState(() {
        _pushNotifications = value;
      });
    } catch (e) {
      // Handle error
    }
  }

  Future<void> _toggleTheme(bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('dark_mode', value);
      setState(() {
        _isDarkMode = value;
      });
      // The main app will detect the change and rebuild automatically
    } catch (e) {
      // Handle error
    }
  }

  Future<void> _selectLanguage() async {
    final selected = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Language'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: _languages.map((lang) {
            return RadioListTile<String>(
              title: Text(lang),
              value: lang,
              groupValue: _selectedLanguage,
              onChanged: (value) {
                Navigator.of(context).pop(value);
              },
            );
          }).toList(),
        ),
      ),
    );

    if (selected != null && selected != _selectedLanguage) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('language', selected);
        setState(() {
          _selectedLanguage = selected;
        });
      } catch (e) {
        // Handle error
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BaseScaffold(
      title: 'Settings',
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Push Notifications'),
                    value: _pushNotifications,
                    onChanged: _savePushNotifications,
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: const Text('Theme'),
                    subtitle: Text(_isDarkMode ? 'Dark' : 'Light'),
                    value: _isDarkMode,
                    onChanged: _toggleTheme,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    title: const Text('Language'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _selectedLanguage,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                    onTap: _selectLanguage,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Card(
              child: ListTile(title: Text('App Version'), trailing: Text('1.0.0')),
            ),
          ],
        ),
      ),
    );
  }
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isEditing = false;
  final _name = TextEditingController(text: 'Platform Admin');
  final _email = TextEditingController(text: 'admin@wellbeing.app');

  @override
  Widget build(BuildContext context) {
    return BaseScaffold(
      title: 'Profile',
      actions: [
        IconButton(
          icon: Icon(_isEditing ? Icons.save : Icons.edit),
          onPressed: () => setState(() => _isEditing = !_isEditing),
        )
      ],
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              children: [
                const CircleAvatar(radius: 50, child: Icon(Icons.person, size: 60)),
                const SizedBox(height: 32),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.person),
                          title: const Text('Name'),
                          subtitle: _isEditing ? TextField(controller: _name) : Text(_name.text),
                        ),
                        const Divider(),
                        ListTile(
                          leading: const Icon(Icons.email),
                          title: const Text('Email'),
                          subtitle: _isEditing ? TextField(controller: _email) : Text(_email.text),
                        ),
                        const Divider(),
                        const ListTile(
                          leading: Icon(Icons.phone),
                          title: Text('Phone'),
                          subtitle: Text('+91 98765 43210'),
                        ),
                      ],
                    ),
                  ),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}