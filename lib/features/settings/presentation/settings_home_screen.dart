import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../providers/auth_provider.dart';
import '../../../../theme/pulse_theme.dart';
import '../../../../widgets/common.dart';
import '../domain/settings_catalog.dart';
import 'settings_navigator.dart';
import 'widgets/settings_tiles.dart';

class SettingsHomeScreen extends StatefulWidget {
  const SettingsHomeScreen({super.key});

  @override
  State<SettingsHomeScreen> createState() => _SettingsHomeScreenState();
}

class _SettingsHomeScreenState extends State<SettingsHomeScreen> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user!;
    final results = SettingsCatalog.search(_query);
    final searching = _query.trim().isNotEmpty;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 120,
            title: const Text('Settings'),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Theme.of(context).colorScheme.primary.withValues(alpha: 0.16),
                      Theme.of(context).scaffoldBackgroundColor,
                    ],
                  ),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => openSettingsSection(context, SettingsSectionId.profile),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: PulseColors.border.withValues(alpha: 0.45)),
                    ),
                    child: Row(
                      children: [
                        PulseAvatar(name: user.displayName, url: user.avatarUrl, size: 58),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.displayName,
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                              ),
                              Text(
                                '@${user.username}',
                                style: const TextStyle(color: PulseColors.onSurfaceVariant),
                              ),
                              if ((user.bio ?? '').isNotEmpty)
                                Text(
                                  user.bio!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12, color: PulseColors.onSurfaceVariant),
                                ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: Theme.of(context).colorScheme.outline),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _search,
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: 'Search settings',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: searching
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () {
                              _search.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                    filled: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                if (searching) ...[
                  const SettingsSectionHeader('Results'),
                  SettingsGroupCard(
                    children: [
                      if (results.isEmpty)
                        const ListTile(title: Text('No matching settings'))
                      else
                        for (final e in results)
                          SettingsNavTile(
                            icon: e.icon,
                            title: e.title,
                            subtitle: e.subtitle,
                            highlight: _query,
                            onTap: () => openSettingsSection(context, e.id),
                          ),
                    ],
                  ),
                ] else ...[
                  const SettingsSectionHeader('Account & privacy'),
                  SettingsGroupCard(
                    children: [
                      for (final e in SettingsCatalog.items.where(
                        (e) =>
                            e.id == SettingsSectionId.account ||
                            e.id == SettingsSectionId.privacy ||
                            e.id == SettingsSectionId.security ||
                            e.id == SettingsSectionId.devices,
                      ))
                        SettingsNavTile(
                          icon: e.icon,
                          title: e.title,
                          subtitle: e.subtitle,
                          onTap: () => openSettingsSection(context, e.id),
                        ),
                    ],
                  ),
                  const SettingsSectionHeader('Preferences'),
                  SettingsGroupCard(
                    children: [
                      for (final e in SettingsCatalog.items.where(
                        (e) =>
                            e.id == SettingsSectionId.chats ||
                            e.id == SettingsSectionId.calls ||
                            e.id == SettingsSectionId.notifications ||
                            e.id == SettingsSectionId.appearance ||
                            e.id == SettingsSectionId.storage,
                      ))
                        SettingsNavTile(
                          icon: e.icon,
                          title: e.title,
                          subtitle: e.subtitle,
                          onTap: () => openSettingsSection(context, e.id),
                        ),
                    ],
                  ),
                  const SettingsSectionHeader('System'),
                  SettingsGroupCard(
                    children: [
                      for (final e in SettingsCatalog.items.where(
                        (e) =>
                            e.id == SettingsSectionId.language ||
                            e.id == SettingsSectionId.accessibility ||
                            e.id == SettingsSectionId.help ||
                            e.id == SettingsSectionId.about ||
                            e.id == SettingsSectionId.advanced,
                      ))
                        SettingsNavTile(
                          icon: e.icon,
                          title: e.title,
                          subtitle: e.subtitle,
                          onTap: () => openSettingsSection(context, e.id),
                        ),
                    ],
                  ),
                ],
              ]),
            ),
          ),
        ],
      ),
    );
  }
}
