import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'audio_call_theme.dart';

Future<AudioOutputRoute?> showAudioDeviceSheet(
  BuildContext context, {
  required AudioOutputRoute current,
}) {
  return showModalBottomSheet<AudioOutputRoute>(
    context: context,
    backgroundColor: AudioCallTheme.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    builder: (ctx) {
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Audio output', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
              ),
            ),
            for (final route in AudioOutputRoute.values)
              ListTile(
                leading: Icon(route.icon, color: current == route ? AudioCallTheme.accent : Colors.white70),
                title: Text(route.label, style: const TextStyle(color: Colors.white)),
                trailing: current == route ? const Icon(Icons.check_rounded, color: AudioCallTheme.accent) : null,
                onTap: () {
                  HapticFeedback.selectionClick();
                  Navigator.pop(ctx, route);
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      );
    },
  );
}

class AudioKeypadOverlay extends StatelessWidget {
  const AudioKeypadOverlay({super.key, required this.onDigit, required this.onClose});

  final ValueChanged<String> onDigit;
  final VoidCallback onClose;

  static const _keys = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
    ['*', '0', '#'],
  ];

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black54,
      child: SafeArea(
        child: Center(
          child: Container(
            margin: const EdgeInsets.all(24),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AudioCallTheme.surface,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Text('Keypad', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
                    const Spacer(),
                    IconButton(onPressed: onClose, icon: const Icon(Icons.close_rounded, color: Colors.white70)),
                  ],
                ),
                for (final row in _keys)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      for (final d in row)
                        Padding(
                          padding: const EdgeInsets.all(8),
                          child: Material(
                            color: const Color(0xFF221C28),
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () {
                                HapticFeedback.lightImpact();
                                onDigit(d);
                              },
                              child: SizedBox(
                                width: 64,
                                height: 64,
                                child: Center(
                                  child: Text(d, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w600)),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
