import 'package:flutter/material.dart';

import 'package:common/api/api_client.dart';
import 'package:common/widgets/widgets.dart';
import 'login_screen.dart';
import '../services/language_service.dart';
import '../services/theme_service.dart';
import '../l10n/app_localizations.dart';
import '../widgets/localized_widget_mixin.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> with LocalizedWidgetMixin {
  final ApiClient _api = ApiClient();
  final LanguageService _languageService = LanguageService.instance;
  final ThemeService _themeService = ThemeService.instance;

  bool _loading = true;
  bool _updating = false;
  String? _error;
  UserSettings? _settings;

  @override
  void initState() {
    super.initState();
    _load();
    // Sync language service with settings when loaded
    _languageService.addListener(_onLanguageChanged);
  }
  
  @override
  void dispose() {
    _languageService.removeListener(_onLanguageChanged);
    super.dispose();
  }
  
  void _onLanguageChanged() {
    // Language changed, rebuild to show new locale
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _api.fetchUserSettings();
      if (!mounted) return;
      
      // Sync language service with backend settings
      if (data.language.isNotEmpty) {
        await _languageService.setLanguage(data.language);
      }
      
      // Sync theme service with backend settings
      if (_themeService.isDarkMode != data.prefersDarkMode) {
        await _themeService.setDarkMode(data.prefersDarkMode);
      }
      
      setState(() {
        _settings = data;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Unable to load settings. $error';
      });
    }
  }

  Future<void> _updateSettings({
    bool? notificationsEnabled,
    bool? prefersDarkMode,
    String? language,
  }) async {
    if (_settings == null) return;
    final previous = _settings!;
    final updated = previous.copyWith(
      notificationsEnabled: notificationsEnabled,
      prefersDarkMode: prefersDarkMode,
      language: language,
    );
    setState(() {
      _settings = updated;
      _updating = true;
    });

    try {
      final result = await _api.updateUserSettings(
        notificationsEnabled: updated.notificationsEnabled,
        prefersDarkMode: updated.prefersDarkMode,
        language: updated.language,
      );
      if (!mounted) return;
      
      // Update app language if language was changed
      if (language != null && language != previous.language) {
        await _languageService.setLanguage(language);
      }
      
      // Update theme if dark mode was changed
      if (prefersDarkMode != null && prefersDarkMode != previous.prefersDarkMode) {
        await _themeService.setDarkMode(prefersDarkMode);
      }
      
      setState(() {
        _settings = result;
        _updating = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _settings = previous;
        _updating = false;
      });
      final l10n = AppLocalizations.of(context);
      showErrorSnackBar(context, l10n != null ? '${l10n.translate("update_failed")}: $error' : 'Update failed: $error');
    }
  }

  Future<void> _logout() async {
    final l10n = AppLocalizations.of(context);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        final theme = Theme.of(context);
        final colorScheme = theme.colorScheme;
        return AlertDialog(
          title: Text(
            l10n?.logout ?? 'Logout',
            style: TextStyle(color: colorScheme.onSurface),
          ),
          content: Text(
            l10n?.logoutConfirmation ?? 'Are you sure you want to logout?',
            style: TextStyle(color: colorScheme.onSurface),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n?.cancel ?? 'Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n?.logout ?? 'Logout'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    await _api.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  void _openAccountBottomSheet() {
    final settings = _settings;
    if (settings == null) {
      return;
    }
    final theme = Theme.of(context);
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => Container(
        color: Theme.of(context).scaffoldBackgroundColor,
        padding: const EdgeInsets.all(20),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Account details',
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              _AccountDetailRow(label: 'Name', value: settings.fullName ?? 'Not set'),
              _AccountDetailRow(label: 'Email', value: settings.email ?? 'Not set'),
              _AccountDetailRow(label: 'Nickname', value: settings.nickname ?? 'Not set'),
              _AccountDetailRow(label: 'Phone', value: settings.phone ?? 'Not set'),
              _AccountDetailRow(
                label: 'Age',
                value: settings.age != null ? settings.age.toString() : 'Not set',
              ),
              _AccountDetailRow(label: 'Gender', value: settings.gender ?? 'Not set'),
              const SizedBox(height: 12),
              Text(
                'To update these details, visit the profile section on the dashboard.',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).primaryColor;

    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Settings')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _error!,
                  style: const TextStyle(color: Colors.red),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _load,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final settings = _settings!;
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n?.settings ?? 'Settings'),
        backgroundColor: primary,
        actions: [
          if (_updating)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Theme.of(context).colorScheme.onPrimary,
                ),
              ),
            ),
        ],
      ),
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SizedBox(height: 8),
          _SettingsCard(
            child: ListTile(
              leading: Icon(Icons.person_outline, color: primary),
              title: Text(
                l10n?.account ?? 'Account',
                style: TextStyle(color: Theme.of(context).textTheme.titleMedium?.color, fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                l10n?.manageAccountDetails ?? 'Manage your account details',
                style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color),
              ),
              trailing: Icon(Icons.chevron_right, color: Theme.of(context).textTheme.bodySmall?.color),
              onTap: _openAccountBottomSheet,
            ),
          ),
          const SizedBox(height: 12),
          _SettingsCard(
            child: SwitchListTile(
              value: settings.notificationsEnabled,
              activeThumbColor: primary,
              title: Text(
                l10n?.notifications ?? 'Notifications',
                style: TextStyle(color: Theme.of(context).textTheme.titleMedium?.color, fontWeight: FontWeight.w600),
              ),
              subtitle: Text(l10n?.receiveUpdates ?? 'Receive updates and reminders',
                  style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color)),
              onChanged: (value) => _updateSettings(notificationsEnabled: value),
            ),
          ),
          const SizedBox(height: 12),
          _SettingsCard(
            child: SwitchListTile(
              value: settings.prefersDarkMode,
              activeThumbColor: primary,
              activeTrackColor: primary.withOpacity(0.5),
              inactiveThumbColor: Theme.of(context).brightness == Brightness.dark
                  ? Colors.grey[200]
                  : Colors.grey[300],
              inactiveTrackColor: Theme.of(context).brightness == Brightness.dark
                  ? Colors.grey[600]
                  : Colors.grey[400],
              title: Text(
                l10n?.useDarkMode ?? 'Use dark mode',
                style: TextStyle(color: Theme.of(context).textTheme.titleMedium?.color, fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                l10n?.reduceEyeStrain ?? 'Reduce eye strain and save battery',
                style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color),
              ),
              onChanged: (value) => _updateSettings(prefersDarkMode: value),
            ),
          ),
          const SizedBox(height: 12),
          _SettingsCard(
            child: ListTile(
              leading: Icon(Icons.language, color: primary),
              title: Text(
                l10n?.language ?? 'Language',
                style: TextStyle(color: Theme.of(context).textTheme.titleMedium?.color, fontWeight: FontWeight.w600),
              ),
              subtitle: Text(settings.language, style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color)),
              trailing: Icon(Icons.chevron_right, color: Theme.of(context).textTheme.bodySmall?.color),
              onTap: () async {
                final selection = await showModalBottomSheet<String>(
                  context: context,
                  builder: (context) => _LanguageSelector(current: settings.language),
                );
                if (selection != null && selection != settings.language) {
                  _updateSettings(language: selection);
                }
              },
            ),
          ),
          const SizedBox(height: 12),
          _SettingsCard(
            child: ListTile(
              leading: Icon(Icons.lock_outline, color: primary),
              title: Text(
                l10n?.privacySecurity ?? 'Privacy & Security',
                style: TextStyle(color: Theme.of(context).textTheme.titleMedium?.color, fontWeight: FontWeight.w600),
              ),
              subtitle: Text(l10n?.managePermissions ?? 'Manage permissions and data',
                  style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color)),
              trailing: Icon(Icons.chevron_right, color: Theme.of(context).textTheme.bodySmall?.color),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const _InfoPage(
                    title: 'Privacy & Security',
                    message:
                        'Your privacy matters to us. All personal data is stored securely and used only to improve your wellness experience.',
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _SettingsCard(
            child: ListTile(
              leading: Icon(Icons.info_outline, color: primary),
              title: Text(
                l10n?.about ?? 'About',
                style: TextStyle(color: Theme.of(context).textTheme.titleMedium?.color, fontWeight: FontWeight.w600),
              ),
              subtitle: Text(l10n?.appVersion ?? 'App version and legal info',
                  style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color)),
              trailing: Icon(Icons.chevron_right, color: Theme.of(context).textTheme.bodySmall?.color),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const _InfoPage(
                    title: 'About Soul Support',
                    message:
                        'Soul Support is your companion for mindful living, combining personalised routines, expert guidance, and community support.',
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _SettingsCard(
            child: ListTile(
              leading: Icon(Icons.rule, color: primary),
              title: Text(
                l10n?.termsConditions ?? 'Terms & Conditions',
                style: TextStyle(color: Theme.of(context).textTheme.titleMedium?.color, fontWeight: FontWeight.w600),
              ),
              trailing: Icon(Icons.chevron_right, color: Theme.of(context).textTheme.bodySmall?.color),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const _InfoPage(
                    title: 'Terms & Conditions',
                    message:
                        'By using Soul Support you agree to our community guidelines and consent to receive wellbeing-related updates.',
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _SettingsCard(
            child: ListTile(
              leading: Icon(Icons.support_agent, color: primary),
              title: Text(
                l10n?.contactFeedback ?? 'Contact & Feedback',
                style: TextStyle(color: Theme.of(context).textTheme.titleMedium?.color, fontWeight: FontWeight.w600),
              ),
              trailing: Icon(Icons.chevron_right, color: Theme.of(context).textTheme.bodySmall?.color),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const _InfoPage(
                    title: 'Contact & Feedback',
                    message:
                        'We would love to hear from you. Drop us a message at support@soulsupport.example for feedback or assistance.',
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Theme.of(context).colorScheme.onPrimary,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: _logout,
              child: Text(
                l10n?.logout ?? 'Logout',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      child: child,
    );
  }
}

class _LanguageSelector extends StatelessWidget {
  const _LanguageSelector({required this.current});

  final String current;

  @override
  Widget build(BuildContext context) {
    final languages = LanguageService.supportedLanguages;
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: languages
            .map(
              (lang) => ListTile(
                title: Text(lang, style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color)),
                trailing: current == lang ? const Icon(Icons.check, color: Colors.teal) : null,
                onTap: () => Navigator.pop(context, lang),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _AccountDetailRow extends StatelessWidget {
  const _AccountDetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
                style: TextStyle(
                fontWeight: FontWeight.w600,
                  color: Theme.of(context).textTheme.bodySmall?.color,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoPage extends StatelessWidget {
  const _InfoPage({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        backgroundColor: const Color(0xFF8B5FBF),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          message,
          style: const TextStyle(fontSize: 16, height: 1.5),
        ),
      ),
    );
  }
}

