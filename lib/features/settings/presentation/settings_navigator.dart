import 'package:flutter/material.dart';

import '../domain/settings_catalog.dart';
import 'screens/about_settings_screen.dart';
import 'screens/accessibility_settings_screen.dart';
import 'screens/account_settings_screen.dart';
import 'screens/advanced_settings_screen.dart';
import 'screens/appearance_settings_screen.dart';
import 'screens/call_settings_screen.dart';
import 'screens/chat_settings_screen.dart';
import 'screens/devices_settings_screen.dart';
import 'screens/help_settings_screen.dart';
import 'screens/language_settings_screen.dart';
import 'screens/notifications_settings_screen.dart';
import 'screens/privacy_settings_screen.dart';
import 'screens/profile_settings_screen.dart';
import 'screens/security_settings_screen.dart';
import 'screens/storage_settings_screen.dart';

Future<void> openSettingsSection(BuildContext context, SettingsSectionId id) {
  final page = switch (id) {
    SettingsSectionId.profile => const ProfileSettingsScreen(),
    SettingsSectionId.account => const AccountSettingsScreen(),
    SettingsSectionId.privacy => const PrivacySettingsScreen(),
    SettingsSectionId.security => const SecuritySettingsScreen(),
    SettingsSectionId.chats => const ChatSettingsScreen(),
    SettingsSectionId.calls => const CallSettingsScreen(),
    SettingsSectionId.notifications => const NotificationsSettingsScreen(),
    SettingsSectionId.appearance => const AppearanceSettingsScreen(),
    SettingsSectionId.storage => const StorageSettingsScreen(),
    SettingsSectionId.language => const LanguageSettingsScreen(),
    SettingsSectionId.accessibility => const AccessibilitySettingsScreen(),
    SettingsSectionId.devices => const DevicesSettingsScreen(),
    SettingsSectionId.help => const HelpSettingsScreen(),
    SettingsSectionId.about => const AboutSettingsScreen(),
    SettingsSectionId.advanced => const AdvancedSettingsScreen(),
  };
  return Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
}
