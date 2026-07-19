import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../widgets/settings_tiles.dart';

class HelpSettingsScreen extends StatelessWidget {
  const HelpSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Help & support')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SettingsGroupCard(
            children: [
              ListTile(
                leading: const Icon(Icons.quiz_outlined),
                title: const Text('FAQ'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _open(context, 'https://example.com/pulse/faq'),
              ),
              ListTile(
                leading: const Icon(Icons.mail_outline),
                title: const Text('Contact support'),
                onTap: () => _open(context, 'mailto:support@pulse.chat'),
              ),
              ListTile(
                leading: const Icon(Icons.bug_report_outlined),
                title: const Text('Report a bug'),
                onTap: () => _open(context, 'mailto:bugs@pulse.chat?subject=Pulse%20bug'),
              ),
              ListTile(
                leading: const Icon(Icons.lightbulb_outline),
                title: const Text('Feature request'),
                onTap: () => _open(context, 'mailto:ideas@pulse.chat?subject=Feature%20request'),
              ),
              ListTile(
                leading: const Icon(Icons.privacy_tip_outlined),
                title: const Text('Privacy policy'),
                onTap: () => _open(context, 'https://example.com/pulse/privacy'),
              ),
              ListTile(
                leading: const Icon(Icons.gavel_outlined),
                title: const Text('Terms of service'),
                onTap: () => _open(context, 'https://example.com/pulse/terms'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _open(BuildContext context, String url) async {
    final uri = Uri.parse(url);
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not open $url')));
    }
  }
}
