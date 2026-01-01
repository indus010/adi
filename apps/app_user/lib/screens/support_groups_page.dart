import 'dart:async';
import 'package:flutter/material.dart';

import 'package:common/api/api_client.dart';
import 'package:common/widgets/widgets.dart';
// Conditional import for web URL opening
import 'url_launcher_stub.dart'
    if (dart.library.html) 'url_launcher_web.dart' as url_launcher;

class SupportGroupsPage extends StatefulWidget {
  const SupportGroupsPage({super.key});

  @override
  State<SupportGroupsPage> createState() => _SupportGroupsPageState();
}

class _SupportGroupsPageState extends State<SupportGroupsPage> {
  final ApiClient _api = ApiClient();

  bool _loading = true;
  bool _refreshing = false;
  String? _error;
  List<SupportGroupItem> _groups = const [];
  // Global social media links (collected from all groups)
  String _globalDiscordLink = '';
  String _globalTelegramLink = '';
  String _globalWhatsappLink = '';
  String _globalInstagramLink = '';
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadGroups();
    // Auto-refresh every 5 seconds to detect admin changes (URLs, create/delete groups)
    // This ensures URLs updated by admin are reflected quickly in the user app
    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (mounted) {
        _loadGroups(showLoader: false);
      }
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadGroups({bool showLoader = true}) async {
    if (showLoader) {
      setState(() {
        _loading = true;
        _error = null;
      });
    } else {
      setState(() {
        _refreshing = true;
        _error = null;
      });
    }

    try {
      final groups = await _api.fetchSupportGroups();
      if (!mounted) return;
      
      // Collect global social media links from all groups (any group that has a link)
      String discordLink = '';
      String telegramLink = '';
      String whatsappLink = '';
      String instagramLink = '';
      
      // Collect global social media links from all groups (fallback for groups without specific links)
      // Admin can update URLs for each group individually, and they will be used first
      // If a group doesn't have its own link, we use the first available link from any group as fallback
      for (final group in groups) {
        if (group.discordLink.isNotEmpty && discordLink.isEmpty) {
          discordLink = group.discordLink;
        }
        if (group.telegramLink.isNotEmpty && telegramLink.isEmpty) {
          telegramLink = group.telegramLink;
        }
        if (group.whatsappLink.isNotEmpty && whatsappLink.isEmpty) {
          whatsappLink = group.whatsappLink;
        }
        if (group.instagramLink.isNotEmpty && instagramLink.isEmpty) {
          instagramLink = group.instagramLink;
        }
      }
      
      setState(() {
        _groups = groups;
        _globalDiscordLink = discordLink;
        _globalTelegramLink = telegramLink;
        _globalWhatsappLink = whatsappLink;
        _globalInstagramLink = instagramLink;
        _loading = false;
        _refreshing = false;
      });
    } on ApiClientException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
        _refreshing = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to load support groups. Please try again. ($error)';
        _loading = false;
        _refreshing = false;
      });
    }
  }

  Future<void> _handleRefresh() => _loadGroups(showLoader: false);

  Future<void> _toggleMembership(SupportGroupItem group) async {
    // If leaving, directly leave without showing dialog
    if (group.isJoined) {
      await _leaveGroup(group);
      return;
    }

    // If joining, show platform selection dialog
    await _showJoinPlatformDialog(group);
  }

  Future<void> _leaveGroup(SupportGroupItem group) async {
    final useContext = context;
    try {
      final updated = await _api.updateSupportGroupMembership(
        slug: group.slug,
        action: SupportGroupAction.leave,
      );
      if (!mounted) return;
      setState(() {
        _groups = [
          for (final item in _groups)
            if (item.slug == updated.slug) updated else item,
        ];
      });
      showSuccessSnackBar(useContext, 'Left ${updated.name}');
    } on ApiClientException catch (error) {
      if (!mounted) return;
      showErrorSnackBar(useContext, error.message);
    } catch (error) {
      if (!mounted) return;
      showErrorSnackBar(useContext, 'Unable to leave group. Please try again. ($error)');
    }
  }

  Future<void> _showJoinPlatformDialog(SupportGroupItem group) async {
    // Always show all platforms for all groups
    // Use group's own links first, fall back to global links if group doesn't have them
    final availablePlatforms = <Map<String, dynamic>>[];
    
    // Helper function to check if URL is valid (has content beyond base URL)
    // More lenient - accepts any non-empty URL that looks valid
    bool isValidJoinUrl(String url) {
      if (url.isEmpty) return false;
      final trimmed = url.trim();
      // Accept any URL that starts with http:// or https://
      if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
        return false;
      }
      
        // Filter out base URLs without actual join links
      final normalized = trimmed.toLowerCase();
        final baseUrls = [
          'https://discord.gg/',
          'https://discord.gg',
          'http://discord.gg/',
          'http://discord.gg',
          'https://t.me/',
          'https://t.me',
          'http://t.me/',
          'http://t.me',
          'https://wa.me/',
          'https://wa.me',
          'http://wa.me/',
          'http://wa.me',
          'https://instagram.com/',
          'https://instagram.com',
          'http://instagram.com/',
          'http://instagram.com',
        ];
      
      // Check if it's exactly a base URL (with or without trailing slash)
      if (baseUrls.contains(normalized)) {
        return false;
      }
      
      // Check if it's a base URL with trailing slash (or without)
      for (final base in baseUrls) {
        final baseLower = base.toLowerCase();
        if (normalized == baseLower || normalized == '$baseLower/') {
          return false;
        }
      }
      
        // If it starts with base URL and has more content, it's valid
        for (final base in baseUrls) {
        final baseLower = base.toLowerCase();
        if (normalized.startsWith(baseLower) && normalized.length > baseLower.length) {
          // Make sure there's actual content after the base URL
          final afterBase = normalized.substring(baseLower.length);
          if (afterBase.isNotEmpty && afterBase != '/') {
            return true;
          }
        }
      }
      
      // Any other full URL that doesn't match base URLs is valid
        return true;
      }
    
    // Always add all platforms - use group's link first, then global, or empty if neither exists
    // Bright, vibrant colors for all groups (matching Anxiety Support style)
    // Discord
    final discordUrl = group.discordLink.isNotEmpty 
        ? group.discordLink 
        : (_globalDiscordLink.isNotEmpty ? _globalDiscordLink : '');
    final discordValid = isValidJoinUrl(discordUrl);
      availablePlatforms.add({
        'name': 'Discord',
        'icon': Icons.chat_bubble_outline,
      'color': const Color(0xFF5865F2), // Bright blue circle
        'url': discordUrl,
      'isValid': discordValid,
      });
    
    // Telegram
    final telegramUrl = group.telegramLink.isNotEmpty 
        ? group.telegramLink 
        : (_globalTelegramLink.isNotEmpty ? _globalTelegramLink : '');
    final telegramValid = isValidJoinUrl(telegramUrl);
      availablePlatforms.add({
        'name': 'Telegram',
        'icon': Icons.send,
      'color': const Color(0xFF2AABEE), // Bright teal/light blue circle
        'url': telegramUrl,
      'isValid': telegramValid,
      });
    
    // WhatsApp
    final whatsappUrl = group.whatsappLink.isNotEmpty 
        ? group.whatsappLink 
        : (_globalWhatsappLink.isNotEmpty ? _globalWhatsappLink : '');
    final whatsappValid = isValidJoinUrl(whatsappUrl);
      availablePlatforms.add({
        'name': 'WhatsApp',
        'icon': Icons.chat,
      'color': const Color(0xFF25D366), // Bright green circle
        'url': whatsappUrl,
      'isValid': whatsappValid,
      });
    
    // Instagram
    final instagramUrl = group.instagramLink.isNotEmpty 
        ? group.instagramLink 
        : (_globalInstagramLink.isNotEmpty ? _globalInstagramLink : '');
    final instagramValid = isValidJoinUrl(instagramUrl);
      availablePlatforms.add({
        'name': 'Instagram',
        'icon': Icons.camera_alt,
      'color': const Color(0xFFE4405F), // Bright pink/red circle
        'url': instagramUrl,
      'isValid': instagramValid,
    });
    
    // Note: URLs are automatically refreshed every 5 seconds from the server
    // Admin can update URLs at any time, and they will be reflected in the user app

    // Always show dialog when user clicks Join
    // Show dialog with platform options - icons are clickable and redirect to admin-configured links
    final shouldJoin = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (context) => _JoinPlatformDialog(
        groupName: group.name,
        platforms: availablePlatforms,
        onPlatformTap: (url) async {
          // Open the URL when icon is clicked (links from admin settings)
          await _openUrl(url);
        },
      ),
    );

    if (!mounted) return;

    // Join the group if user confirmed (clicked "Join Group" button)
    // If user dismissed dialog or clicked "Cancel", don't join
    if (shouldJoin == true) {
      await _joinGroup(group);
    }
  }

  Future<void> _joinGroup(SupportGroupItem group) async {
    final useContext = context;
    try {
      final updated = await _api.updateSupportGroupMembership(
        slug: group.slug,
        action: SupportGroupAction.join,
      );
      if (!mounted) return;
      setState(() {
        _groups = [
          for (final item in _groups)
            if (item.slug == updated.slug) updated else item,
        ];
      });
      showSuccessSnackBar(useContext, 'Joined ${updated.name}');
    } on ApiClientException catch (error) {
      if (!mounted) return;
      showErrorSnackBar(useContext, error.message);
    } catch (error) {
      if (!mounted) return;
      showErrorSnackBar(useContext, 'Unable to join group. Please try again. ($error)');
    }
  }

  // ------------------------------
  //   SOCIAL MEDIA LINK OPENER
  // ------------------------------
  // Opens URLs that are configured by admin in the admin app
  // URLs are automatically refreshed every 5 seconds to get latest updates
  Future<void> _openUrl(String url) async {
    try {
      if (url.isEmpty) {
        if (mounted) {
          showErrorSnackBar(context, 'No link available for this platform.');
        }
        return;
      }
      
      final uri = Uri.tryParse(url);
      if (uri == null) {
        if (mounted) {
          showErrorSnackBar(context, 'Invalid URL: $url');
        }
        return;
      }

      final launched = await url_launcher.launchUrl(uri);
      
      if (!launched && mounted) {
        showErrorSnackBar(context, 'Unable to open link. Please try again.');
      }
    } catch (e) {
      if (mounted) {
        showErrorSnackBar(context, 'Error opening link: $e');
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Support Groups'),
        backgroundColor: const Color(0xFF8B5FBF),
        elevation: 0,
      ),
      backgroundColor: const Color(0xFFFDFBFF),
      body: SafeArea(
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading && !_refreshing) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _loadGroups,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _handleRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Join safe, supportive communities to share and grow together.',
            style: TextStyle(
              fontSize: 16,
              height: 1.5,
              color: Color(0xFF1A1B41),
            ),
          ),
          const SizedBox(height: 20),

          ..._groups.map(_buildGroupCard),

          const SizedBox(height: 30),

          const Center(
            child: Text(
              'You are never alone — someone understands what you feel.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontStyle: FontStyle.italic,
                fontSize: 14,
                color: Color(0xFF6B6B8E),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // -----------------------------
  //  SUPPORT GROUP CARD
  // -----------------------------
  Widget _buildGroupCard(SupportGroupItem group) {
    IconData icon;
    switch (group.icon) {
      case 'work_outline_rounded':
        icon = Icons.work_outline_rounded;
        break;
      case 'favorite_outline_rounded':
        icon = Icons.favorite_outline_rounded;
        break;
      case 'self_improvement_rounded':
        icon = Icons.self_improvement_rounded;
        break;
      case 'people_alt_rounded':
      default:
        icon = Icons.people_alt_rounded;
        break;
    }


    return Card(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      margin: const EdgeInsets.symmetric(vertical: 8),
      elevation: 2,
        child: Padding(
          padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Group header with icon, name, description, and join button
            Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF8B5FBF).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: const Color(0xFF8B5FBF),
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      group.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1A1B41),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      group.description,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.4,
                        color: Color(0xFF6B6B8E),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => _toggleMembership(group),
                  borderRadius: BorderRadius.circular(20),
                  child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: group.isJoined
                      ? const Color(0xFF8B5FBF)
                      : Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  group.isJoined ? 'Joined' : 'Join',
                  style: TextStyle(
                    color: group.isJoined ? Colors.white : Colors.black87,
                    fontWeight: FontWeight.w600,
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
    );
  }

}

// -----------------------------
//  JOIN PLATFORM DIALOG
// -----------------------------
class _JoinPlatformDialog extends StatelessWidget {
  const _JoinPlatformDialog({
    required this.groupName,
    required this.platforms,
    required this.onPlatformTap,
  });

  final String groupName;
  final List<Map<String, dynamic>> platforms;
  final Future<void> Function(String url) onPlatformTap;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Join $groupName'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Click on a platform icon to join:',
              style: TextStyle(
                fontSize: 14,
                color: Color(0xFF6B6B8E),
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 20),
            // Always display all platforms in a single row - icons styled like Telegram (solid colored circle with white icon)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: platforms.map((platform) {
                final url = platform['url'] as String;
                final name = platform['name'] as String;
                final icon = platform['icon'] as IconData;
                final color = platform['color'] as Color;
                final isValid = platform['isValid'] as bool? ?? false;
                final isInstagram = name == 'Instagram';
                
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Material(
                      color: Colors.transparent,
                    child: InkWell(
                      onTap: () async {
                          // Always try to open URL, even if invalid (will show error message)
                          // URLs are automatically refreshed from server, so always use latest
                          if (url.isNotEmpty) {
                        await onPlatformTap(url);
                          } else {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('No link available for $name. Admin may add it later.'),
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            }
                          }
                      },
                        borderRadius: BorderRadius.circular(50),
                        child: Opacity(
                          opacity: isValid ? 1.0 : 0.5,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Solid colored circle with white icon inside - bright vibrant colors
                              // Instagram uses gradient, others use solid bright color
                              Container(
                                width: 64,
                                height: 64,
                    decoration: BoxDecoration(
                                  // Instagram gets bright gradient, others get solid bright color
                                  color: isInstagram ? null : color,
                                  gradient: isInstagram ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                                      Color(0xFFF56040), // Bright orange
                                      Color(0xFFE1306C), // Bright pink
                                      Color(0xFFC13584), // Bright purple-pink
                        ],
                                  ) : null,
                                  shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                                      color: color.withOpacity(0.4),
                                      blurRadius: 10,
                                      offset: const Offset(0, 3),
                                      spreadRadius: 1,
                                    ),
                                  ],
                          ),
                          child: Icon(
                            icon,
                                  color: Colors.white,
                            size: 32,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          name,
                          style: TextStyle(
                                  color: isValid ? Colors.black87 : Colors.grey,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 11,
                          ),
                          textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                        ),
                      ],
                          ),
                    ),
                  ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
            const Text(
              'Tap any icon to open the link',
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF6B6B8E),
                fontStyle: FontStyle.italic,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, true),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF8B5FBF),
            foregroundColor: Colors.white,
          ),
          child: const Text('Join Group'),
        ),
      ],
    );
  }
}
