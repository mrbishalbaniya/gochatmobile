import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/env.dart';
import '../providers/auth_provider.dart';
import '../theme/pulse_theme.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user!;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: Column(
              children: [
                PulseAvatar(name: user.displayName, url: user.avatarUrl, size: 72),
                const SizedBox(height: 12),
                Text(
                  user.displayName,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                ),
                Text(
                  '@${user.username}',
                  style: const TextStyle(color: PulseColors.onSurfaceVariant),
                ),
                Text(
                  user.email,
                  style: const TextStyle(color: PulseColors.onSurfaceVariant, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: PulseColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: PulseColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const BrandText('PULSE', fontSize: 12, letterSpacing: 3),
                const SizedBox(height: 8),
                Text(
                  'API: ${Env.apiBaseUrl}',
                  style: const TextStyle(fontSize: 12, color: PulseColors.onSurfaceVariant),
                ),
                const SizedBox(height: 4),
                Text(
                  'WS: ${Env.wsUrl}',
                  style: const TextStyle(fontSize: 12, color: PulseColors.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          OutlinedButton(
            onPressed: () async {
              await auth.logout();
              if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: PulseColors.error,
              side: const BorderSide(color: PulseColors.error),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
            ),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
  }
}
