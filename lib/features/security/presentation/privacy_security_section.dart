import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../application/app_lock_controller.dart';
import '../application/privacy_controller.dart';
import '../crypto/crypto_service.dart';
import '../device/integrity_checker.dart';

/// Privacy + security controls for Settings.
class PrivacySecuritySection extends StatelessWidget {
  const PrivacySecuritySection({super.key});

  @override
  Widget build(BuildContext context) {
    final privacy = context.watch<PrivacyController>();
    final lock = context.watch<AppLockController>();
    final crypto = context.read<CryptoService>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Privacy', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              SwitchListTile(
                title: const Text('Read receipts'),
                subtitle: const Text('Let others know when you read messages'),
                value: privacy.prefs.readReceiptsEnabled,
                onChanged: privacy.setReadReceipts,
              ),
              SwitchListTile(
                title: const Text('Last seen'),
                subtitle: const Text('Show when you were last online'),
                value: privacy.prefs.lastSeenVisible,
                onChanged: privacy.setLastSeenVisible,
              ),
              SwitchListTile(
                title: const Text('Typing indicators'),
                subtitle: const Text('Send typing and recording status'),
                value: privacy.prefs.typingIndicatorsEnabled,
                onChanged: privacy.setTypingIndicators,
              ),
              SwitchListTile(
                title: const Text('Online status'),
                value: privacy.prefs.onlineStatusVisible,
                onChanged: privacy.setOnlineStatusVisible,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text('Security', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Card(
          child: Column(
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
                subtitle: const Text('Hide content in recents and screen capture (Android)'),
                value: lock.blockScreenshots,
                onChanged: lock.setBlockScreenshots,
              ),
              ListTile(
                leading: Icon(
                  crypto.messagesAreE2ee ? Icons.verified_user : Icons.shield_outlined,
                ),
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
                subtitle: const Text('Tap to check'),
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
        ),
      ],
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
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('PINs do not match')),
            );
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
