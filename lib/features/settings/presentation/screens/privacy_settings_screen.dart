import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../security/application/privacy_controller.dart';
import '../widgets/settings_tiles.dart';

class PrivacySettingsScreen extends StatelessWidget {
  const PrivacySettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final privacy = context.watch<PrivacyController>();

    return Scaffold(
      appBar: AppBar(title: const Text('Privacy')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SettingsSectionHeader('Who can see my info'),
          SettingsGroupCard(
            children: [
              SwitchListTile(
                title: const Text('Last seen'),
                subtitle: const Text('Show when you were last online'),
                value: privacy.prefs.lastSeenVisible,
                onChanged: privacy.setLastSeenVisible,
              ),
              SwitchListTile(
                title: const Text('Online status'),
                value: privacy.prefs.onlineStatusVisible,
                onChanged: privacy.setOnlineStatusVisible,
              ),
              SwitchListTile(
                title: const Text('Profile photo'),
                subtitle: const Text('Local preference until visibility API expands'),
                value: privacy.prefs.profilePhotoVisible,
                onChanged: privacy.setProfilePhotoVisible,
              ),
              SwitchListTile(
                title: const Text('About / bio'),
                value: privacy.prefs.aboutVisible,
                onChanged: privacy.setAboutVisible,
              ),
            ],
          ),
          const SettingsSectionHeader('Messaging'),
          SettingsGroupCard(
            children: [
              SwitchListTile(
                title: const Text('Read receipts'),
                value: privacy.prefs.readReceiptsEnabled,
                onChanged: privacy.setReadReceipts,
              ),
              SwitchListTile(
                title: const Text('Typing indicators'),
                value: privacy.prefs.typingIndicatorsEnabled,
                onChanged: privacy.setTypingIndicators,
              ),
              SwitchListTile(
                title: const Text('Disappearing messages default'),
                value: privacy.prefs.disappearingMessagesDefault,
                onChanged: privacy.setDisappearingDefault,
              ),
            ],
          ),
          const SettingsSectionHeader('Safety'),
          SettingsGroupCard(
            children: [
              ListTile(
                leading: const Icon(Icons.block),
                title: const Text('Blocked users'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Open a chat menu to block someone')),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.group_off_outlined),
                title: const Text('Group invites'),
                subtitle: const Text('Everyone · configurable when API lands'),
              ),
              ListTile(
                leading: const Icon(Icons.call_end_outlined),
                title: const Text('Calls from unknown users'),
                subtitle: const Text('Allow · configurable when API lands'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
