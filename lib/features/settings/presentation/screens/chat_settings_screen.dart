import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../application/chat_prefs_controller.dart';
import '../widgets/settings_tiles.dart';

class ChatSettingsScreen extends StatelessWidget {
  const ChatSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<ChatPrefsController>();

    return Scaffold(
      appBar: AppBar(title: const Text('Chats')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SettingsSectionHeader('Reading'),
          SettingsGroupCard(
            children: [
              ListTile(
                title: const Text('Font size'),
                subtitle: Slider(
                  value: prefs.fontScale,
                  min: 0.85,
                  max: 1.4,
                  divisions: 11,
                  label: '${(prefs.fontScale * 100).round()}%',
                  onChanged: (v) => prefs.setFontScale(v),
                ),
              ),
              SwitchListTile(
                title: const Text('Enter to send'),
                subtitle: const Text('Return key sends the message'),
                value: prefs.enterToSend,
                onChanged: prefs.setEnterToSend,
              ),
              SwitchListTile(
                title: const Text('Swipe to reply'),
                value: prefs.swipeToReply,
                onChanged: prefs.setSwipeToReply,
              ),
              ListTile(
                title: const Text('Bubble corner radius'),
                subtitle: Slider(
                  value: prefs.bubbleRadius.toDouble(),
                  min: 8,
                  max: 28,
                  divisions: 20,
                  label: '${prefs.bubbleRadius}',
                  onChanged: (v) => prefs.setBubbleRadius(v.round()),
                ),
              ),
            ],
          ),
          const SettingsSectionHeader('Media'),
          SettingsGroupCard(
            children: [
              SwitchListTile(
                title: const Text('Auto-download on Wi‑Fi'),
                value: prefs.autoDownloadWifi,
                onChanged: prefs.setAutoDownloadWifi,
              ),
              SwitchListTile(
                title: const Text('Auto-download on mobile data'),
                value: prefs.autoDownloadMobile,
                onChanged: prefs.setAutoDownloadMobile,
              ),
            ],
          ),
          const SettingsSectionHeader('Look'),
          SettingsGroupCard(
            children: [
              ListTile(
                title: const Text('Chat wallpaper'),
                subtitle: Text(prefs.wallpaperId),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  final id = await showModalBottomSheet<String>(
                    context: context,
                    builder: (ctx) => SafeArea(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final w in ['default', 'soft', 'night', 'mint'])
                            ListTile(
                              title: Text(w),
                              onTap: () => Navigator.pop(ctx, w),
                            ),
                        ],
                      ),
                    ),
                  );
                  if (id != null) await prefs.setWallpaper(id);
                },
              ),
              SwitchListTile(
                title: const Text('Wallpaper blur'),
                value: prefs.wallpaperBlur,
                onChanged: (v) => prefs.setWallpaper(prefs.wallpaperId, blur: v),
              ),
              ListTile(
                title: const Text('Time format'),
                subtitle: Text(prefs.timeFormat == '12h' ? '12-hour' : '24-hour'),
                onTap: () => prefs.setTimeFormat(prefs.timeFormat == '12h' ? '24h' : '12h'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
