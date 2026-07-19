import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../notifications/notification_permissions.dart';
import '../../../notifications/notification_settings.dart';
import '../../../../services/api_client.dart';
import '../widgets/settings_tiles.dart';

class NotificationsSettingsScreen extends StatelessWidget {
  const NotificationsSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final notif = context.watch<NotificationSettings>();

    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SettingsGroupCard(
            children: [
              SwitchListTile(
                title: const Text('Enable notifications'),
                value: notif.enabled,
                onChanged: (v) async {
                  final api = context.read<ApiClient>();
                  await notif.setEnabled(v);
                  try {
                    await api.updateChatSettings(notificationEnabled: v);
                  } catch (_) {}
                },
              ),
              SwitchListTile(
                title: const Text('Message alerts'),
                value: notif.messageNotifs,
                onChanged: notif.enabled ? (v) => notif.setMessageNotifs(v) : null,
              ),
              SwitchListTile(
                title: const Text('Group alerts'),
                value: notif.groupNotifs,
                onChanged: notif.enabled ? (v) => notif.setGroupNotifs(v) : null,
              ),
              SwitchListTile(
                title: const Text('Call alerts'),
                value: notif.callNotifs,
                onChanged: notif.enabled ? (v) => notif.setCallNotifs(v) : null,
              ),
              SwitchListTile(
                title: const Text('Show message preview'),
                value: notif.showPreview,
                onChanged: notif.enabled ? (v) => notif.setShowPreview(v) : null,
              ),
              SwitchListTile(
                title: const Text('Sound'),
                value: notif.sound,
                onChanged: notif.enabled
                    ? (v) async {
                        final api = context.read<ApiClient>();
                        await notif.setSound(v);
                        try {
                          await api.updateChatSettings(soundEnabled: v);
                        } catch (_) {}
                      }
                    : null,
              ),
              SwitchListTile(
                title: const Text('Vibration'),
                value: notif.vibration,
                onChanged: notif.enabled ? (v) => notif.setVibration(v) : null,
              ),
              SwitchListTile(
                title: const Text('Badge count'),
                value: notif.badgeEnabled,
                onChanged: notif.enabled ? (v) => notif.setBadgeEnabled(v) : null,
              ),
              ListTile(
                leading: const Icon(Icons.notifications_active_outlined),
                title: const Text('System notification settings'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => const NotificationPermissionManager().openSystemSettings(),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
