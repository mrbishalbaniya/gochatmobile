import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../security/application/app_lock_controller.dart';
import '../../../security/crypto/crypto_service.dart';
import '../../../security/device/integrity_checker.dart';
import '../widgets/settings_tiles.dart';

class SecuritySettingsScreen extends StatelessWidget {
  const SecuritySettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final lock = context.watch<AppLockController>();
    final crypto = context.read<CryptoService>();

    return Scaffold(
      appBar: AppBar(title: const Text('Security')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SettingsSectionHeader('App lock'),
          SettingsGroupCard(
            children: [
              ListTile(
                leading: const Icon(Icons.lock_outline),
                title: Text(lock.enabled ? 'App lock enabled' : 'Enable app lock'),
                subtitle: const Text('PIN and optional biometrics'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _configureLock(context, lock),
              ),
              if (lock.enabled) ...[
                SwitchListTile(
                  title: const Text('Biometric unlock'),
                  subtitle: const Text('Fingerprint or Face ID'),
                  value: lock.biometricsEnabled,
                  onChanged: (v) async {
                    if (v && !await lock.canUseBiometrics()) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Biometrics unavailable on this device')),
                        );
                      }
                      return;
                    }
                    await lock.setBiometrics(v);
                  },
                ),
                SwitchListTile(
                  title: const Text('Lock when leaving app'),
                  value: lock.hideAppPreview,
                  onChanged: lock.setHideAppPreview,
                ),
                ListTile(
                  leading: const Icon(Icons.lock_clock_outlined),
                  title: const Text('Lock now'),
                  onTap: lock.lockNow,
                ),
              ],
              SwitchListTile(
                title: const Text('Block screenshots'),
                subtitle: const Text('Hide content in recents (Android)'),
                value: lock.blockScreenshots,
                onChanged: lock.setBlockScreenshots,
              ),
            ],
          ),
          const SettingsSectionHeader('Encryption'),
          SettingsGroupCard(
            children: [
              ListTile(
                leading: Icon(crypto.messagesAreE2ee ? Icons.verified_user : Icons.shield_outlined),
                title: const Text('Message protection'),
                subtitle: Text(crypto.messageSecurityLabel),
              ),
              ListTile(
                leading: const Icon(Icons.call_outlined),
                title: const Text('Call protection'),
                subtitle: Text(crypto.callSecurityLabel),
              ),
              ListTile(
                leading: const Icon(Icons.phonelink_lock_outlined),
                title: const Text('Device integrity'),
                onTap: () async {
                  final report = await const IntegrityChecker().check();
                  if (!context.mounted) return;
                  final label = switch (report.status) {
                    IntegrityStatus.ok => 'No elevated risk detected',
                    IntegrityStatus.debugger => 'Debug build detected',
                    IntegrityStatus.emulator => 'Emulator environment detected',
                    IntegrityStatus.rootedOrJailbroken => 'Compromised device signals',
                    IntegrityStatus.unknown => 'Unable to assess',
                  };
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(label)));
                },
              ),
            ],
          ),
          const SettingsSectionHeader('Sessions'),
          SettingsGroupCard(
            children: [
              ListTile(
                leading: const Icon(Icons.devices_rounded),
                title: const Text('Trusted devices'),
                subtitle: const Text('See Connected devices for session list'),
              ),
              ListTile(
                leading: const Icon(Icons.notification_important_outlined),
                title: const Text('Security alerts'),
                subtitle: const Text('Login and unlock events are audited locally'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _configureLock(BuildContext context, AppLockController lock) async {
    final pin = TextEditingController();
    final confirm = TextEditingController();
    try {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(lock.enabled ? 'Disable app lock' : 'Set app lock PIN'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: pin,
                obscureText: true,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: lock.enabled ? 'Current PIN' : 'New PIN (4+ digits)',
                ),
              ),
              if (!lock.enabled) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: confirm,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Confirm PIN'),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('OK')),
          ],
        ),
      );
      if (ok != true) return;
      if (lock.enabled) {
        await lock.disable(pin.text.trim());
      } else {
        if (pin.text.trim() != confirm.text.trim()) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PINs do not match')));
          }
          return;
        }
        await lock.enableWithPin(pin.text.trim());
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e'.replaceFirst('Exception: ', '').replaceFirst('Bad state: ', ''))),
        );
      }
    } finally {
      pin.dispose();
      confirm.dispose();
    }
  }
}
