import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../providers/auth_provider.dart';
import '../widgets/settings_tiles.dart';

class DevicesSettingsScreen extends StatelessWidget {
  const DevicesSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;

    return Scaffold(
      appBar: AppBar(title: const Text('Connected devices')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SettingsSectionHeader('This device'),
          SettingsGroupCard(
            children: [
              ListTile(
                leading: Icon(
                  defaultTargetPlatform == TargetPlatform.iOS ? Icons.phone_iphone : Icons.phone_android,
                ),
                title: Text(_platformLabel()),
                subtitle: Text(user == null ? 'Signed out' : 'Signed in as @${user.username}'),
                trailing: const Chip(label: Text('Current', style: TextStyle(fontSize: 11))),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Multi-device session lists and remote logout will appear here when the devices API is exposed. Device tokens already register via POST /devices.',
            style: TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }

  String _platformLabel() {
    if (kIsWeb) return 'Web browser';
    return switch (defaultTargetPlatform) {
      TargetPlatform.iOS => 'iPhone / iPad',
      TargetPlatform.android => 'Android phone',
      TargetPlatform.macOS => 'Mac',
      TargetPlatform.windows => 'Windows',
      _ => 'This device',
    };
  }
}
