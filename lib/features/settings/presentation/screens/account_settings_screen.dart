import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../providers/auth_provider.dart';
import '../../../../theme/pulse_theme.dart';
import '../widgets/settings_tiles.dart';

class AccountSettingsScreen extends StatelessWidget {
  const AccountSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user!;

    return Scaffold(
      appBar: AppBar(title: const Text('Account')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SettingsGroupCard(
            children: [
              ListTile(
                leading: const Icon(Icons.email_outlined),
                title: const Text('Email'),
                subtitle: Text(user.email),
                trailing: const Text('Managed', style: TextStyle(fontSize: 12)),
              ),
              ListTile(
                leading: const Icon(Icons.phone_outlined),
                title: const Text('Phone number'),
                subtitle: const Text('Not linked yet'),
                onTap: () => _soon(context),
              ),
              ListTile(
                leading: const Icon(Icons.password_outlined),
                title: const Text('Change password'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _soon(context),
              ),
              ListTile(
                leading: const Icon(Icons.phonelink_lock_outlined),
                title: const Text('Two-factor authentication'),
                subtitle: const Text('Coming soon'),
                onTap: () => _soon(context),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SettingsGroupCard(
            children: [
              ListTile(
                leading: const Icon(Icons.download_outlined),
                title: const Text('Export account data'),
                onTap: () => _soon(context),
              ),
              ListTile(
                leading: const Icon(Icons.logout_rounded),
                title: const Text('Log out'),
                onTap: () async {
                  await auth.logout();
                  if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
                },
              ),
              ListTile(
                leading: const Icon(Icons.devices_other_outlined),
                title: const Text('Log out all devices'),
                subtitle: const Text('Ends other sessions when API is available'),
                onTap: () => _soon(context),
              ),
              ListTile(
                leading: const Icon(Icons.delete_forever_outlined, color: PulseColors.error),
                title: const Text('Delete account', style: TextStyle(color: PulseColors.error)),
                onTap: () => _soon(context),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _soon(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('This action will use a dedicated account API when available')),
    );
  }
}
