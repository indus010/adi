import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:common/api/api_client.dart';
import '../l10n/app_localizations.dart';
import '../services/content_translation_service.dart';
import '../widgets/localized_widget_mixin.dart';

class AffirmationsPage extends StatefulWidget {
  const AffirmationsPage({super.key});

  @override
  State<AffirmationsPage> createState() => _AffirmationsPageState();
}

class _AffirmationsPageState extends State<AffirmationsPage> with LocalizedWidgetMixin {
  final ApiClient _api = ApiClient();
  final ContentTranslationService _translationService = ContentTranslationService.instance;
  AffirmationItem? _dailyAffirmation;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadDailyAffirmation();
  }

  Future<void> _loadDailyAffirmation() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final affirmation = await _api.fetchDailyAffirmation();
      if (mounted) {
        setState(() {
          _dailyAffirmation = affirmation;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        final l10n = AppLocalizations.of(context);
        setState(() {
          _error = l10n?.failedToLoadAffirmation ?? 'Failed to load daily affirmation: $e';
          _loading = false;
        });
      }
    }
  }

  void _copyAffirmation() {
    if (_dailyAffirmation == null) return;
    final l10n = AppLocalizations.of(context);
    final textToCopy = _translationService.translateAffirmation(_dailyAffirmation!.text, context);
    Clipboard.setData(ClipboardData(text: textToCopy));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n?.affirmationCopied ?? 'Affirmation copied to clipboard'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _shareAffirmation() async {
    if (_dailyAffirmation == null) return;
    final l10n = AppLocalizations.of(context);
    final textToShare = _translationService.translateAffirmation(_dailyAffirmation!.text, context);
    
    try {
      await Share.share(
        textToShare,
        subject: l10n?.affirmationShareSubject ?? 'Daily Affirmation from SoulSupport',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to share: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final translatedAffirmation = _dailyAffirmation != null
        ? _translationService.translateAffirmation(_dailyAffirmation!.text, context)
        : null;
    
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n?.dailyAffirmation ?? 'Daily Affirmation'),
        backgroundColor: theme.appBarTheme.backgroundColor,
        iconTheme: IconThemeData(color: theme.appBarTheme.foregroundColor),
        actions: [
          if (_error != null || !_loading)
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _loadDailyAffirmation,
              tooltip: l10n?.refresh ?? 'Refresh',
            ),
        ],
      ),
      body: _loading
          ? Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(colorScheme.primary),
              ),
            )
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline, size: 64, color: Colors.red),
                      const SizedBox(height: 16),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32.0),
                        child: Text(
                          _error!,
                          style: const TextStyle(color: Colors.red),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: _loadDailyAffirmation,
                        icon: const Icon(Icons.refresh),
                        label: Text(l10n?.retry ?? 'Retry'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: colorScheme.primary,
                          foregroundColor: colorScheme.onPrimary,
                        ),
                      ),
                    ],
                  ),
                )
              : _dailyAffirmation == null
                  ? Center(
                      child: Text(l10n?.noAffirmationAvailable ?? 'No affirmation available'),
                    )
                  : SingleChildScrollView(
                      child: Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: Column(
                          children: [
                            // Main affirmation card
                            Card(
                              elevation: 4,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                              color: theme.cardColor,
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(20),
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      colorScheme.primary.withOpacity(0.1),
                                      colorScheme.primary.withOpacity(0.05),
                                    ],
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(32.0),
                                  child: Column(
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.favorite,
                                            color: colorScheme.primary.withOpacity(0.7),
                                            size: 24,
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            l10n?.yourDailyAffirmation ?? 'Your Daily Affirmation',
                                            style: TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.w700,
                                              color: colorScheme.primary,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Icon(
                                            Icons.favorite,
                                            color: colorScheme.primary.withOpacity(0.7),
                                            size: 24,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 32),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 24,
                                          vertical: 32,
                                        ),
                                        decoration: BoxDecoration(
                                          color: theme.cardColor,
                                          borderRadius: BorderRadius.circular(20),
                                          boxShadow: [
                                            BoxShadow(
                                              color: colorScheme.primary
                                                  .withOpacity(0.15),
                                              blurRadius: 20,
                                              spreadRadius: 2,
                                              offset: const Offset(0, 8),
                                            ),
                                            BoxShadow(
                                              color: Colors.black.withOpacity(
                                                theme.brightness == Brightness.dark ? 0.3 : 0.05
                                              ),
                                              blurRadius: 15,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: Center(
                                          child: Text(
                                            translatedAffirmation ?? _dailyAffirmation!.text,
                                            style: TextStyle(
                                              fontSize: 24,
                                              color: colorScheme.onSurface,
                                              fontWeight: FontWeight.w500,
                                              height: 1.6,
                                              letterSpacing: 0.3,
                                            ),
                                            textAlign: TextAlign.center,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 32),
                                      // Action buttons
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                        children: [
                                          _buildActionButton(
                                            icon: Icons.copy,
                                            onPressed: _copyAffirmation,
                                            tooltip: l10n?.copy ?? 'Copy',
                                            color: const Color(0xFF8B5FBF),
                                          ),
                                          _buildActionButton(
                                            icon: Icons.share,
                                            onPressed: _shareAffirmation,
                                            tooltip: l10n?.share ?? 'Share',
                                            color: colorScheme.primary,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 24),
                                      // Info text
                                      Text(
                                        l10n?.affirmationUpdatesDaily ?? 'This affirmation updates automatically each day',
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: colorScheme.onSurface.withOpacity(0.6),
                                          fontStyle: FontStyle.italic,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required VoidCallback onPressed,
    required String tooltip,
    Color? color,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(30),
          child: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: color?.withOpacity(0.1) ?? Colors.grey.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: color ?? Colors.black87,
              size: 28,
            ),
          ),
        ),
      ),
    );
  }
}
