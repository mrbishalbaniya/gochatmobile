import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../application/accessibility_controller.dart';
import '../widgets/settings_tiles.dart';

class AccessibilitySettingsScreen extends StatelessWidget {
  const AccessibilitySettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final a11y = context.watch<AccessibilityController>();

    return Scaffold(
      appBar: AppBar(title: const Text('Accessibility')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SettingsGroupCard(
            children: [
              SwitchListTile(
                title: const Text('Larger text'),
                value: a11y.largeText,
                onChanged: a11y.setLargeText,
              ),
              SwitchListTile(
                title: const Text('Bold text'),
                value: a11y.boldText,
                onChanged: a11y.setBoldText,
              ),
              SwitchListTile(
                title: const Text('High contrast'),
                value: a11y.highContrast,
                onChanged: a11y.setHighContrast,
              ),
              SwitchListTile(
                title: const Text('Reduce motion'),
                subtitle: const Text('Prefer shorter animations where possible'),
                value: a11y.reduceMotion,
                onChanged: a11y.setReduceMotion,
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Pulse uses semantic labels on primary controls. TalkBack and VoiceOver work with Flutter’s accessibility tree.',
            style: TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }
}
