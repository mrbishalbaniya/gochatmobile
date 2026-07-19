import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../application/language_controller.dart';
import '../widgets/settings_tiles.dart';

class LanguageSettingsScreen extends StatelessWidget {
  const LanguageSettingsScreen({super.key});

  static const _options = <(String?, String)>[
    (null, 'System default'),
    ('en', 'English'),
    ('es', 'Español'),
    ('fr', 'Français'),
    ('de', 'Deutsch'),
    ('hi', 'हिन्दी'),
    ('ne', 'नेपाली'),
    ('ar', 'العربية (RTL-ready)'),
  ];

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageController>();

    return Scaffold(
      appBar: AppBar(title: const Text('Language')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SettingsGroupCard(
            children: [
              for (final opt in _options)
                RadioListTile<String?>(
                  title: Text(opt.$2),
                  value: opt.$1,
                  groupValue: lang.locale?.languageCode,
                  onChanged: (code) => lang.setLocale(code == null ? null : Locale(code)),
                ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Full translations ship with ARB files. Locale selection is persisted and ready for MaterialApp.locale.',
            style: TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }
}
