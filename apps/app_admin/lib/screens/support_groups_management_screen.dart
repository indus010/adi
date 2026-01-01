import 'dart:async';
import 'package:flutter/material.dart';
import 'package:common/api/api_client.dart';
import '../widgets/base_scaffold.dart';

class SupportGroupsManagementScreen extends StatefulWidget {
  const SupportGroupsManagementScreen({super.key});

  @override
  State<SupportGroupsManagementScreen> createState() => _SupportGroupsManagementScreenState();
}

class _SupportGroupsManagementScreenState extends State<SupportGroupsManagementScreen> {
  final ApiClient _api = ApiClient();
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _groups = [];
  String _searchQuery = '';

  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadGroups();
    _startAutoRefresh();
  }

  void _startAutoRefresh() {
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (mounted) {
        _loadGroups(silent: true);
      }
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadGroups({bool silent = false}) async {
    setState(() {
      if (!silent) {
        _loading = true;
      }
      _error = null;
    });

    try {
      final groupsJson = await _api.fetchAdminSupportGroups().timeout(
        const Duration(seconds: 8),
        onTimeout: () => throw TimeoutException('Support groups loading timed out'),
      );
      setState(() {
        _groups = groupsJson.map((group) => {
          'id': group['id'] as int? ?? 0,
          'slug': group['slug']?.toString() ?? '',
          'name': group['name']?.toString() ?? '',
          'description': group['description']?.toString() ?? '',
          'icon': group['icon']?.toString() ?? '',
          'is_joined': false, // Not relevant for admin view
          'membership_count': group['membership_count'] as int? ?? 0,
          'discord_link': group['discord_link']?.toString() ?? '',
          'telegram_link': group['telegram_link']?.toString() ?? '',
          'whatsapp_link': group['whatsapp_link']?.toString() ?? '',
          'instagram_link': group['instagram_link']?.toString() ?? '',
        } as Map<String, dynamic>).toList();
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  List<Map<String, dynamic>> get _filteredGroups {
    if (_searchQuery.isEmpty) {
      return _groups;
    }
    final query = _searchQuery.toLowerCase();
    return _groups.where((group) {
      final name = (group['name'] ?? '').toString().toLowerCase();
      final description = (group['description'] ?? '').toString().toLowerCase();
      final slug = (group['slug'] ?? '').toString().toLowerCase();
      return name.contains(query) || description.contains(query) || slug.contains(query);
    }).toList();
  }

  void _showCreateDialog() {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final descriptionCtrl = TextEditingController();
    final iconCtrl = TextEditingController();
    // Pre-fill with base URLs - admin only needs to add the join link part
    final discordCtrl = TextEditingController(text: 'https://discord.gg/');
    final telegramCtrl = TextEditingController(text: 'https://t.me/');
    final whatsappCtrl = TextEditingController(text: 'https://wa.me/');
    final instagramCtrl = TextEditingController(text: 'https://instagram.com/');

    // Helper function to auto-generate slug from name
    String generateSlug(String name) {
      return name
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9\s-]'), '') // Remove special chars
          .replaceAll(RegExp(r'\s+'), '-') // Replace spaces with hyphens
          .replaceAll(RegExp(r'-+'), '-') // Replace multiple hyphens with single
          .replaceAll(RegExp(r'^-|-$'), ''); // Remove leading/trailing hyphens
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create Support Group'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Name *'),
                  validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: descriptionCtrl,
                  decoration: const InputDecoration(labelText: 'Description'),
                  maxLines: 3,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: iconCtrl,
                  decoration: const InputDecoration(labelText: 'Icon (e.g., work_outline_rounded)'),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Social Media Links',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: discordCtrl,
                  decoration: InputDecoration(
                    labelText: 'Discord Join Link',
                    hintText: 'Add join link (e.g., yourserver123)',
                    prefixIcon: const Icon(Icons.groups, color: Colors.indigo),
                    helperText: 'Full URL: https://discord.gg/yourlink',
                  ),
                  keyboardType: TextInputType.url,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: telegramCtrl,
                  decoration: InputDecoration(
                    labelText: 'Telegram Join Link',
                    hintText: 'Add join link (e.g., yourchannel)',
                    prefixIcon: const Icon(Icons.send, color: Colors.blue),
                    helperText: 'Full URL: https://t.me/yourlink',
                  ),
                  keyboardType: TextInputType.url,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: whatsappCtrl,
                  decoration: InputDecoration(
                    labelText: 'WhatsApp Join Link',
                    hintText: 'Add phone number or group link (e.g., 1234567890)',
                    prefixIcon: const Icon(Icons.message, color: Colors.green),
                    helperText: 'Full URL: https://wa.me/yourlink',
                  ),
                  keyboardType: TextInputType.url,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: instagramCtrl,
                  decoration: InputDecoration(
                    labelText: 'Instagram Join Link',
                    hintText: 'Add username or link (e.g., yourusername)',
                    prefixIcon: const Icon(Icons.camera_alt, color: Colors.pinkAccent),
                    helperText: 'Full URL: https://instagram.com/yourlink',
                  ),
                  keyboardType: TextInputType.url,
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
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.pop(context);
                // Combine base URLs with user input (remove base if user entered full URL)
                String buildLink(String baseUrl, String input) {
                  final trimmed = input.trim();
                  if (trimmed.isEmpty) return '';
                  // If user entered full URL, use it; otherwise append to base
                  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
                    return trimmed;
                  }
                  return baseUrl + trimmed;
                }
                
                // Auto-generate slug from name
                final groupName = nameCtrl.text.trim();
                final autoSlug = generateSlug(groupName);
                
                await _createGroup({
                  'name': groupName,
                  'slug': autoSlug,
                  'description': descriptionCtrl.text.trim(),
                  'icon': iconCtrl.text.trim(),
                  'discord_link': buildLink('https://discord.gg/', discordCtrl.text.trim()),
                  'telegram_link': buildLink('https://t.me/', telegramCtrl.text.trim()),
                  'whatsapp_link': buildLink('https://wa.me/', whatsappCtrl.text.trim()),
                  'instagram_link': buildLink('https://instagram.com/', instagramCtrl.text.trim()),
                });
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  Future<void> _createGroup(Map<String, dynamic> data) async {
    try {
      await _api.createSupportGroup(data);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Support group created successfully'), backgroundColor: Colors.green),
        );
        _loadGroups();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _showEditDialog(Map<String, dynamic> group) {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: group['name']?.toString() ?? '');
    final descriptionCtrl = TextEditingController(text: group['description']?.toString() ?? '');
    final iconCtrl = TextEditingController(text: group['icon']?.toString() ?? '');
    
    // Helper function to auto-generate slug from name
    String generateSlug(String name) {
      return name
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9\s-]'), '') // Remove special chars
          .replaceAll(RegExp(r'\s+'), '-') // Replace spaces with hyphens
          .replaceAll(RegExp(r'-+'), '-') // Replace multiple hyphens with single
          .replaceAll(RegExp(r'^-|-$'), ''); // Remove leading/trailing hyphens
    }
    
    // Extract join link part from existing URLs, or use base URL if empty
    String extractJoinLink(String? url, String baseUrl) {
      if (url == null || url.trim().isEmpty) return baseUrl;
      final trimmed = url.trim();
      // If URL starts with base URL, extract just the join link part
      if (trimmed.startsWith(baseUrl)) {
        final joinLink = trimmed.substring(baseUrl.length);
        // Return base URL + join link (so admin can edit just the join link part)
        return baseUrl + joinLink;
      }
      // If it's a different format, return as is
      return trimmed;
    }
    
    final discordCtrl = TextEditingController(
      text: extractJoinLink(group['discord_link']?.toString(), 'https://discord.gg/'),
    );
    final telegramCtrl = TextEditingController(
      text: extractJoinLink(group['telegram_link']?.toString(), 'https://t.me/'),
    );
    final whatsappCtrl = TextEditingController(
      text: extractJoinLink(group['whatsapp_link']?.toString(), 'https://wa.me/'),
    );
    final instagramCtrl = TextEditingController(
      text: extractJoinLink(group['instagram_link']?.toString(), 'https://instagram.com/'),
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Support Group'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Name *'),
                  validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: descriptionCtrl,
                  decoration: const InputDecoration(labelText: 'Description'),
                  maxLines: 3,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: iconCtrl,
                  decoration: const InputDecoration(labelText: 'Icon'),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Social Media Links',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: discordCtrl,
                  decoration: InputDecoration(
                    labelText: 'Discord Join Link',
                    hintText: 'Add join link (e.g., yourserver123)',
                    prefixIcon: const Icon(Icons.groups, color: Colors.indigo),
                    helperText: 'Full URL: https://discord.gg/yourlink',
                  ),
                  keyboardType: TextInputType.url,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: telegramCtrl,
                  decoration: InputDecoration(
                    labelText: 'Telegram Join Link',
                    hintText: 'Add join link (e.g., yourchannel)',
                    prefixIcon: const Icon(Icons.send, color: Colors.blue),
                    helperText: 'Full URL: https://t.me/yourlink',
                  ),
                  keyboardType: TextInputType.url,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: whatsappCtrl,
                  decoration: InputDecoration(
                    labelText: 'WhatsApp Join Link',
                    hintText: 'Add phone number or group link (e.g., 1234567890)',
                    prefixIcon: const Icon(Icons.message, color: Colors.green),
                    helperText: 'Full URL: https://wa.me/yourlink',
                  ),
                  keyboardType: TextInputType.url,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: instagramCtrl,
                  decoration: InputDecoration(
                    labelText: 'Instagram Join Link',
                    hintText: 'Add username or link (e.g., yourusername)',
                    prefixIcon: const Icon(Icons.camera_alt, color: Colors.pinkAccent),
                    helperText: 'Full URL: https://instagram.com/yourlink',
                  ),
                  keyboardType: TextInputType.url,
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
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.pop(context);
                // Combine base URLs with user input (remove base if user entered full URL)
                String buildLink(String baseUrl, String input) {
                  final trimmed = input.trim();
                  if (trimmed.isEmpty) return '';
                  // If user entered full URL, use it; otherwise append to base
                  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
                    return trimmed;
                  }
                  return baseUrl + trimmed;
                }
                
                // Auto-generate slug from name when updating
                final groupName = nameCtrl.text.trim();
                final autoSlug = generateSlug(groupName);
                
                await _updateGroup(group['id'], {
                  'name': groupName,
                  'slug': autoSlug,
                  'description': descriptionCtrl.text.trim(),
                  'icon': iconCtrl.text.trim(),
                  'discord_link': buildLink('https://discord.gg/', discordCtrl.text.trim()),
                  'telegram_link': buildLink('https://t.me/', telegramCtrl.text.trim()),
                  'whatsapp_link': buildLink('https://wa.me/', whatsappCtrl.text.trim()),
                  'instagram_link': buildLink('https://instagram.com/', instagramCtrl.text.trim()),
                });
              }
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }

  Future<void> _updateGroup(int groupId, Map<String, dynamic> data) async {
    try {
      await _api.updateSupportGroup(groupId, data);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Support group updated successfully'), backgroundColor: Colors.green),
        );
        _loadGroups();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _deleteGroup(int groupId, String groupName) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Support Group'),
        content: Text('Are you sure you want to delete "$groupName"? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _api.deleteSupportGroup(groupId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Support group deleted successfully'), backgroundColor: Colors.green),
          );
          _loadGroups();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: ${e.toString()}'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  Future<void> _showMembersDialog(int groupId, String groupName) async {
    try {
      final membersData = await _api.getSupportGroupMembers(groupId);
      if (!mounted) return;

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Members: $groupName'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: (membersData['members'] as List?)?.length ?? 0,
              itemBuilder: (context, index) {
                final member = (membersData['members'] as List)[index] as Map<String, dynamic>;
                return ListTile(
                  title: Text(member['full_name'] ?? member['username'] ?? 'Unknown'),
                  subtitle: Text(member['email'] ?? ''),
                  trailing: Text(
                    member['joined_at'] != null
                        ? DateTime.parse(member['joined_at']).toString().split(' ')[0]
                        : '',
                    style: const TextStyle(fontSize: 12),
                  ),
                );
              },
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
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading members: ${e.toString()}'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BaseScaffold(
      title: 'Support Groups',
      body: _loading && _groups.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Error: $_error', style: const TextStyle(color: Colors.red)),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadGroups,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              decoration: const InputDecoration(
                                hintText: 'Search groups...',
                                prefixIcon: Icon(Icons.search),
                                border: OutlineInputBorder(),
                              ),
                              onChanged: (value) {
                                setState(() {
                                  _searchQuery = value;
                                });
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          ElevatedButton.icon(
                            onPressed: _showCreateDialog,
                            icon: const Icon(Icons.add),
                            label: const Text('Create Group'),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: _filteredGroups.isEmpty
                          ? const Center(child: Text('No support groups found'))
                          : ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: _filteredGroups.length,
                              itemBuilder: (context, index) {
                                final group = _filteredGroups[index];
                                final membershipCount = group['membership_count'] ?? 0;
                                return Card(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  child: ListTile(
                                    isThreeLine: true,
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                    title: Text(group['name']?.toString() ?? 'Unnamed'),
                                    subtitle: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const SizedBox(height: 4),
                                        Text(
                                          group['description']?.toString() ?? 'No description',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 8),
                                        SingleChildScrollView(
                                          scrollDirection: Axis.horizontal,
                                          child: Row(
                                            children: [
                                              Chip(
                                                label: Text('$membershipCount members'),
                                                avatar: const Icon(Icons.people, size: 18),
                                              ),
                                              if (group['discord_link']?.toString().isNotEmpty ?? false)
                                                const Padding(
                                                  padding: EdgeInsets.only(left: 4),
                                                  child: Chip(
                                                    label: Text('Discord'),
                                                    avatar: Icon(Icons.groups, size: 16),
                                                  ),
                                                ),
                                              if (group['telegram_link']?.toString().isNotEmpty ?? false)
                                                const Padding(
                                                  padding: EdgeInsets.only(left: 4),
                                                  child: Chip(
                                                    label: Text('Telegram'),
                                                    avatar: Icon(Icons.send, size: 16),
                                                  ),
                                                ),
                                              if (group['whatsapp_link']?.toString().isNotEmpty ?? false)
                                                const Padding(
                                                  padding: EdgeInsets.only(left: 4),
                                                  child: Chip(
                                                    label: Text('WhatsApp'),
                                                    avatar: Icon(Icons.message, size: 16),
                                                  ),
                                                ),
                                              if (group['instagram_link']?.toString().isNotEmpty ?? false)
                                                const Padding(
                                                  padding: EdgeInsets.only(left: 4),
                                                  child: Chip(
                                                    label: Text('Instagram'),
                                                    avatar: Icon(Icons.camera_alt, size: 16),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    trailing: ConstrainedBox(
                                      constraints: const BoxConstraints(maxWidth: 120),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            icon: const Icon(Icons.people),
                                            tooltip: 'View Members',
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(),
                                            onPressed: () => _showMembersDialog(
                                              group['id'] as int,
                                              group['name']?.toString() ?? 'Unknown',
                                            ),
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.edit),
                                            tooltip: 'Edit',
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(),
                                            onPressed: () => _showEditDialog(group),
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.delete, color: Colors.red),
                                            tooltip: 'Delete',
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(),
                                            onPressed: () => _deleteGroup(
                                              group['id'] as int,
                                              group['name']?.toString() ?? 'Unknown',
                                            ),
                                          ),
                                        ],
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

