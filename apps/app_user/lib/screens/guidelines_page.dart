import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';

class GuidelinesPage extends StatelessWidget {
  const GuidelinesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n?.guidelines ?? 'Guidelines'),
        backgroundColor: theme.appBarTheme.backgroundColor,
      ),
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n?.communityUsageGuidelines ?? 'Community & Usage Guidelines',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n?.ourCommitment ?? 'Our Commitment to a Safe, Supportive Environment',
              style: TextStyle(
                fontSize: 14,
                color: colorScheme.onSurface.withOpacity(0.7),
                fontStyle: FontStyle.italic,
              ),
            ),
            const SizedBox(height: 24),
            _buildSection(
              context,
              l10n?.respectConfidentiality ?? 'Respect & Confidentiality',
              '• Treat all members with dignity and respect\n'
              '• Never share personal information without consent\n'
              '• Maintain strict confidentiality of others\' stories\n'
              '• What is shared in the community stays in the community',
            ),
            const SizedBox(height: 16),
            _buildSection(
              context,
              l10n?.responsibleCommunication ?? 'Responsible Communication',
              '• Use kind and supportive language\n'
              '• Avoid judgment, criticism, or dismissive comments\n'
              '• Listen actively and empathetically\n'
              '• Share personal experiences, not medical advice',
            ),
            const SizedBox(height: 16),
            _buildSection(
              context,
              l10n?.contentStandards ?? 'Content Standards',
              '• No hate speech, discrimination, or harassment\n'
              '• No self-harm, suicide, or crisis content\n'
              '• No spam, advertisements, or commercial promotion\n'
              '• No illegal content or activities',
            ),
            const SizedBox(height: 16),
            _buildSection(
              context,
              'Crisis Support',
              '• If experiencing a crisis, contact emergency services\n'
              '• Call our 24/7 crisis hotline for immediate help\n'
              '• Book an urgent counselling session\n'
              '• Crisis support is not a replacement for professional help',
            ),
            const SizedBox(height: 16),
            _buildSection(
              context,
              'Privacy & Data Protection',
              '• Your data is encrypted and protected\n'
              '• We never sell or share personal information\n'
              '• You can request data deletion anytime\n'
              '• Anonymous usage options are available',
            ),
            const SizedBox(height: 16),
            _buildSection(
              context,
              'Counsellor Conduct',
              '• All counsellors are certified professionals\n'
              '• Sessions are confidential and private\n'
              '• Report any inappropriate behavior immediately\n'
              '• Professional ethics are strictly enforced',
            ),
            const SizedBox(height: 16),
            _buildSection(
              context,
              'Session Etiquette',
              '• Arrive on time or notify in advance of cancellations\n'
              '• Ensure a quiet, private space for sessions\n'
              '• Be honest and open with your counsellor\n'
              '• Cancel with at least 24 hours notice when possible',
            ),
            const SizedBox(height: 16),
            _buildSection(
              context,
              'Consequences of Violations',
              '• First violation: Warning and educational message\n'
              '• Repeated violations: Temporary suspension\n'
              '• Severe violations: Permanent account removal\n'
              '• Legal action for criminal content',
            ),
            const SizedBox(height: 24),
            Builder(
              builder: (context) {
                final theme = Theme.of(context);
                final colorScheme = theme.colorScheme;
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.brightness == Brightness.dark
                        ? colorScheme.primary.withOpacity(0.2)
                        : const Color(0xFFF0EBFF),
                    borderRadius: BorderRadius.circular(12),
                    border: Border(
                      left: BorderSide(
                        color: colorScheme.primary,
                        width: 4,
                      ),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Need Help?',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'If you have questions about these guidelines or need to report a violation, contact our support team at support@soulsupport.com or use the in-app help feature.',
                        style: TextStyle(
                          fontSize: 14,
                          color: colorScheme.onSurface,
                          height: 1.6,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  static Widget _buildSection(BuildContext context, String title, String content) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: colorScheme.primary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          content,
          style: TextStyle(
            fontSize: 14,
            color: colorScheme.onSurface,
            height: 1.8,
          ),
        ),
      ],
    );
  }
}

