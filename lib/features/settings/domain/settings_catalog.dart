import 'package:flutter/material.dart';

/// Catalog entry for settings search + navigation.
enum SettingsSectionId {
  profile,
  account,
  privacy,
  security,
  chats,
  calls,
  notifications,
  appearance,
  storage,
  language,
  accessibility,
  devices,
  help,
  about,
  advanced,
}

class SettingsNavItem {
  const SettingsNavItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.keywords = const [],
  });

  final SettingsSectionId id;
  final String title;
  final String subtitle;
  final IconData icon;
  final List<String> keywords;

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    if (title.toLowerCase().contains(q)) return true;
    if (subtitle.toLowerCase().contains(q)) return true;
    return keywords.any((k) => k.toLowerCase().contains(q));
  }
}

class SettingsCatalog {
  static const items = <SettingsNavItem>[
    SettingsNavItem(
      id: SettingsSectionId.profile,
      title: 'Profile',
      subtitle: 'Photo, name, username, bio',
      icon: Icons.person_outline_rounded,
      keywords: ['avatar', 'display name', 'about', 'status'],
    ),
    SettingsNavItem(
      id: SettingsSectionId.account,
      title: 'Account',
      subtitle: 'Email, password, logout, delete',
      icon: Icons.manage_accounts_outlined,
      keywords: ['password', '2fa', 'export', 'delete account'],
    ),
    SettingsNavItem(
      id: SettingsSectionId.privacy,
      title: 'Privacy',
      subtitle: 'Last seen, receipts, typing, blocks',
      icon: Icons.lock_outline_rounded,
      keywords: ['read receipts', 'online', 'blocked'],
    ),
    SettingsNavItem(
      id: SettingsSectionId.security,
      title: 'Security',
      subtitle: 'App lock, biometrics, sessions',
      icon: Icons.shield_outlined,
      keywords: ['pin', 'fingerprint', 'face', 'devices'],
    ),
    SettingsNavItem(
      id: SettingsSectionId.chats,
      title: 'Chats',
      subtitle: 'Wallpaper, bubbles, enter to send',
      icon: Icons.chat_bubble_outline_rounded,
      keywords: ['font', 'swipe', 'media download', 'emoji'],
    ),
    SettingsNavItem(
      id: SettingsSectionId.calls,
      title: 'Calls',
      subtitle: 'Speaker, camera, quality',
      icon: Icons.call_outlined,
      keywords: ['noise', 'ringtone', 'video', 'audio'],
    ),
    SettingsNavItem(
      id: SettingsSectionId.notifications,
      title: 'Notifications',
      subtitle: 'Sounds, previews, mentions',
      icon: Icons.notifications_outlined,
      keywords: ['vibration', 'badge', 'preview', 'calls'],
    ),
    SettingsNavItem(
      id: SettingsSectionId.appearance,
      title: 'Appearance',
      subtitle: 'Theme, accent, AMOLED',
      icon: Icons.palette_outlined,
      keywords: ['dark', 'light', 'color', 'font'],
    ),
    SettingsNavItem(
      id: SettingsSectionId.storage,
      title: 'Storage & data',
      subtitle: 'Cache, media, clear downloads',
      icon: Icons.sd_storage_outlined,
      keywords: ['cache', 'clear', 'backup', 'export'],
    ),
    SettingsNavItem(
      id: SettingsSectionId.language,
      title: 'Language',
      subtitle: 'App language and formats',
      icon: Icons.language_rounded,
      keywords: ['locale', 'rtl', 'timezone', 'region'],
    ),
    SettingsNavItem(
      id: SettingsSectionId.accessibility,
      title: 'Accessibility',
      subtitle: 'Text size, contrast, motion',
      icon: Icons.accessibility_new_rounded,
      keywords: ['bold', 'screen reader', 'reduce motion'],
    ),
    SettingsNavItem(
      id: SettingsSectionId.devices,
      title: 'Connected devices',
      subtitle: 'Sessions and trusted devices',
      icon: Icons.devices_rounded,
      keywords: ['session', 'logout remote', 'browser'],
    ),
    SettingsNavItem(
      id: SettingsSectionId.help,
      title: 'Help & support',
      subtitle: 'FAQ, contact, report a bug',
      icon: Icons.help_outline_rounded,
      keywords: ['support', 'feature request', 'policy'],
    ),
    SettingsNavItem(
      id: SettingsSectionId.about,
      title: 'About',
      subtitle: 'Version, terms, diagnostics',
      icon: Icons.info_outline_rounded,
      keywords: ['version', 'license', 'pulse'],
    ),
    SettingsNavItem(
      id: SettingsSectionId.advanced,
      title: 'Advanced',
      subtitle: 'Developer and debug options',
      icon: Icons.tune_rounded,
      keywords: ['debug', 'api', 'websocket'],
    ),
  ];

  static List<SettingsNavItem> search(String query) =>
      items.where((e) => e.matches(query)).toList();
}
