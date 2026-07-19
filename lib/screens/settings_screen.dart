import 'package:flutter/material.dart';

import '../features/settings/presentation/settings_home_screen.dart';

/// Entry point used by inbox / deep links — premium settings dashboard.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => const SettingsHomeScreen();
}
