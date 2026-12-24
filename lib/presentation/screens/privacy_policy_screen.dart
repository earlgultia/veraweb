import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/services/external_link_service.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  Future<void> _openContact(BuildContext context, String value) async {
    try {
      await ExternalLinkService.instance.open(value);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open link: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy Policy')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.shield_moon_rounded,
                    color: AppTheme.gold,
                    size: 30,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Your privacy matters',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Veralume is designed to work offline. This policy explains what stays on your device and what is sent when you choose an online feature.',
                    style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          const _PolicySection(
            title: 'Information stored on your device',
            body:
                'Bookmarks, highlights, notes, prayers, reading history, study progress, game rewards, and app settings are stored in Veralume’s private app storage on this device. The app does not require an account, and this information is not synced to a Veralume account. You can clear reading history in Settings; removing the app or clearing its storage through your phone settings may remove locally stored information.',
          ),
          const _PolicySection(
            title: 'Online Bible companions',
            body:
                'If you use Sam-Sam or Yanna online, the question you submit and any Scripture or conversation context included with it are sent to Veralume’s online service and its configured AI provider to generate a reply. Do not include passwords, financial details, or other sensitive personal information. Bible reading and the other offline features do not require this service.',
          ),
          const _PolicySection(
            title: 'Notifications and updates',
            body:
                'Reminder notifications are scheduled on your device. Verse images are saved to Photos or Pictures only when you choose Save image. If you enable update checking, Veralume contacts its update host to check for release information. The app does not use advertising or analytics SDKs.',
          ),
          const _PolicySection(
            title: 'Your choices',
            body:
                'You can turn off reminders, the Daily Verse widget, and automatic update checks in Settings. You can also use Veralume offline and choose not to use the online Bible companion.',
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.email_outlined, color: AppTheme.gold),
                  title: const Text('Privacy questions'),
                  subtitle: const Text('gultia98@gmail.com'),
                  trailing: const Icon(Icons.open_in_new_rounded),
                  onTap: () => _openContact(context, 'mailto:gultia98@gmail.com'),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.language_rounded, color: AppTheme.gold),
                  title: const Text('Official website'),
                  subtitle: const Text('veralumeweb.vercel.app'),
                  trailing: const Icon(Icons.open_in_new_rounded),
                  onTap: () => _openContact(
                    context,
                    'https://veralumeweb.vercel.app',
                  ),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.groups_rounded, color: AppTheme.gold),
                  title: const Text('Facebook page'),
                  subtitle: const Text('facebook.com/veralume.2026'),
                  trailing: const Icon(Icons.open_in_new_rounded),
                  onTap: () => _openContact(
                    context,
                    'https://facebook.com/veralume.2026',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Veralume · ArkByte Technologies',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _PolicySection extends StatelessWidget {
  const _PolicySection({required this.title, required this.body});
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(body, style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.5)),
          ],
        ),
      ),
    ),
  );
}
