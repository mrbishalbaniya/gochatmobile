import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../config/env.dart';
import '../widgets/settings_tiles.dart';

class AdvancedSettingsScreen extends StatelessWidget {
  const AdvancedSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Advanced')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SettingsGroupCard(
            children: [
              ListTile(
                title: const Text('Environment'),
                subtitle: Text(kReleaseMode ? 'Release' : 'Debug'),
              ),
              if (kDebugMode) ...[
                ListTile(
                  title: const Text('API base'),
                  subtitle: Text(Env.apiBaseUrl, style: const TextStyle(fontSize: 12)),
                ),
                ListTile(
                  title: const Text('WebSocket'),
                  subtitle: Text(Env.wsUrl, style: const TextStyle(fontSize: 12)),
                ),
              ] else
                const ListTile(
                  title: Text('Diagnostics'),
                  subtitle: Text('Enable a debug build to inspect endpoints'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
