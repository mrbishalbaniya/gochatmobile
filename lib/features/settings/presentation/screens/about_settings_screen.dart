import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../config/env.dart';
import '../widgets/settings_tiles.dart';

class AboutSettingsScreen extends StatelessWidget {
  const AboutSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Center(
            child: Column(
              children: [
                SizedBox(height: 12),
                Text('PULSE', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: 4)),
                SizedBox(height: 6),
                Text('Chat · Calls · Communities', style: TextStyle(fontSize: 13)),
                SizedBox(height: 4),
                Text('Version 1.0.0', style: TextStyle(fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SettingsGroupCard(
            children: [
              ListTile(
                title: const Text('Licenses'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: 'Pulse Chat',
                  applicationVersion: '1.0.0',
                ),
              ),
              if (kDebugMode)
                ListTile(
                  title: const Text('Copy diagnostics'),
                  onTap: () async {
                    final text = 'Pulse 1.0.0\nAPI: ${Env.apiBaseUrl}\nWS: ${Env.wsUrl}';
                    await Clipboard.setData(ClipboardData(text: text));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Diagnostics copied')),
                      );
                    }
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}
