import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../theme/theme_controller.dart';
import '../widgets/settings_tiles.dart';

class AppearanceSettingsScreen extends StatelessWidget {
  const AppearanceSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeController>();

    return Scaffold(
      appBar: AppBar(title: const Text('Appearance')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SettingsSectionHeader('Theme'),
          SettingsGroupCard(
            children: [
              RadioListTile<ThemeMode>(
                title: const Text('System'),
                value: ThemeMode.system,
                groupValue: theme.mode,
                onChanged: (v) => theme.setMode(v!),
              ),
              RadioListTile<ThemeMode>(
                title: const Text('Light'),
                value: ThemeMode.light,
                groupValue: theme.mode,
                onChanged: (v) => theme.setMode(v!),
              ),
              RadioListTile<ThemeMode>(
                title: const Text('Dark'),
                value: ThemeMode.dark,
                groupValue: theme.mode,
                onChanged: (v) => theme.setMode(v!),
              ),
              SwitchListTile(
                title: const Text('AMOLED dark'),
                subtitle: const Text('Pure black surfaces in dark mode'),
                value: theme.amoled,
                onChanged: theme.mode == ThemeMode.light ? null : theme.setAmoled,
              ),
            ],
          ),
          const SettingsSectionHeader('Accent'),
          SettingsGroupCard(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (var i = 0; i < ThemeController.accentChoices.length; i++)
                      GestureDetector(
                        onTap: () => theme.setAccentIndex(i),
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: ThemeController.accentChoices[i],
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: theme.accentIndex == i ? Colors.white : Colors.transparent,
                              width: 3,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: ThemeController.accentChoices[i].withValues(alpha: 0.4),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
