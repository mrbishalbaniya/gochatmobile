import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../application/call_prefs_controller.dart';
import '../widgets/settings_tiles.dart';

class CallSettingsScreen extends StatelessWidget {
  const CallSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<CallPrefsController>();

    return Scaffold(
      appBar: AppBar(title: const Text('Calls')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SettingsGroupCard(
            children: [
              ListTile(
                title: const Text('Default call type'),
                subtitle: Text(prefs.defaultCallType == 'video' ? 'Video' : 'Voice'),
                onTap: () => prefs.setDefaultCallType(prefs.defaultCallType == 'video' ? 'audio' : 'video'),
              ),
              SwitchListTile(
                title: const Text('Prefer speakerphone'),
                value: prefs.preferSpeaker,
                onChanged: prefs.setPreferSpeaker,
              ),
              SwitchListTile(
                title: const Text('Noise suppression'),
                value: prefs.noiseSuppression,
                onChanged: prefs.setNoiseSuppression,
              ),
              SwitchListTile(
                title: const Text('Echo cancellation'),
                value: prefs.echoCancellation,
                onChanged: prefs.setEchoCancellation,
              ),
              SwitchListTile(
                title: const Text('Vibrate on incoming call'),
                value: prefs.callVibration,
                onChanged: prefs.setCallVibration,
              ),
              ListTile(
                title: const Text('Video quality'),
                subtitle: Text(prefs.videoQuality),
                onTap: () async {
                  final v = await showModalBottomSheet<String>(
                    context: context,
                    builder: (ctx) => SafeArea(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final q in ['auto', 'high', 'balanced', 'data_saver'])
                            ListTile(title: Text(q), onTap: () => Navigator.pop(ctx, q)),
                        ],
                      ),
                    ),
                  );
                  if (v != null) await prefs.setVideoQuality(v);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
