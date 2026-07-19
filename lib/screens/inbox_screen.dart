import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../features/groups/presentation/screens/create_group_screen.dart';
import '../models/models.dart';
import '../providers/auth_provider.dart';
import '../providers/chat_provider.dart';
import '../theme/pulse_theme.dart';
import '../widgets/common.dart';
import 'call_screen.dart';
import 'chat_screen.dart';
import 'settings_screen.dart';

class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key});

  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  final _userSearch = TextEditingController();
  List<User> _userResults = [];
  bool _searchingUsers = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ChatProvider>().loadConversations();
    });
  }

  @override
  void dispose() {
    _userSearch.dispose();
    super.dispose();
  }

  Future<void> _onUserQuery(String q) async {
    if (q.trim().length < 2) {
      setState(() => _userResults = []);
      return;
    }
    setState(() => _searchingUsers = true);
    try {
      final users = await context.read<ChatProvider>().searchUsers(q.trim());
      if (mounted) setState(() => _userResults = users);
    } catch (_) {
      if (mounted) setState(() => _userResults = []);
    } finally {
      if (mounted) setState(() => _searchingUsers = false);
    }
  }

  Future<void> _openChat(String id) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ChatScreen(conversationId: id)),
    );
    if (mounted) context.read<ChatProvider>().loadConversations();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final chat = context.watch<ChatProvider>();
    final me = auth.user!;
    final items = chat.filtered;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Messages',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Call history',
                    onPressed: () => openCallHistory(context),
                    icon: const Icon(Icons.history_rounded),
                  ),
                  IconButton(
                    tooltip: 'Settings',
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const SettingsScreen()),
                    ),
                    icon: const Icon(Icons.settings_outlined),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                onChanged: chat.setSearch,
                decoration: InputDecoration(
                  hintText: 'Search conversations',
                  prefixIcon: const Icon(Icons.search, color: PulseColors.onSurfaceVariant),
                  filled: true,
                  fillColor: PulseColors.surface,
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: const BorderSide(color: PulseColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: const BorderSide(color: PulseColors.border),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  for (final f in const ['all', 'unread', 'archived'])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(f[0].toUpperCase() + f.substring(1)),
                        selected: chat.filter == f,
                        onSelected: (_) => chat.setFilter(f),
                        selectedColor: PulseColors.primary,
                        labelStyle: TextStyle(
                          color: chat.filter == f ? Colors.white : PulseColors.onSurfaceVariant,
                          fontSize: 12,
                        ),
                        backgroundColor: PulseColors.surfaceHigh,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                        side: BorderSide.none,
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'New chat',
                    style: TextStyle(fontSize: 12, color: PulseColors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _userSearch,
                    onChanged: _onUserQuery,
                    decoration: const InputDecoration(
                      hintText: 'Search users…',
                      isDense: true,
                    ),
                  ),
                  if (_searchingUsers)
                    const Padding(
                      padding: EdgeInsets.all(8),
                      child: LinearProgressIndicator(color: PulseColors.primary),
                    ),
                  if (_userResults.isNotEmpty)
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 140),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: _userResults.length,
                        itemBuilder: (context, i) {
                          final u = _userResults[i];
                          return ListTile(
                            dense: true,
                            leading: PulseAvatar(name: u.displayName, url: u.avatarUrl, size: 32),
                            title: Text(u.displayName),
                            subtitle: Text('@${u.username}', style: const TextStyle(fontSize: 12)),
                            onTap: () async {
                              _userSearch.clear();
                              setState(() => _userResults = []);
                              final view = await chat.startDirect(u.id);
                              if (mounted) await _openChat(view.conversation.id);
                            },
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () {
                      final chat = context.read<ChatProvider>();
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const CreateGroupScreen()),
                      ).then((_) {
                        if (mounted) chat.loadConversations();
                      });
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: PulseColors.primary,
                      backgroundColor: PulseColors.primary.withValues(alpha: 0.12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('New group / channel'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const Divider(height: 1, color: PulseColors.border),
            Expanded(
              child: chat.loadingConversations && items.isEmpty
                  ? const Center(child: CircularProgressIndicator(color: PulseColors.primary))
                  : RefreshIndicator(
                      color: PulseColors.primary,
                      onRefresh: chat.loadConversations,
                      child: items.isEmpty
                          ? ListView(
                              children: const [
                                SizedBox(height: 80),
                                Center(
                                  child: Text(
                                    'No conversations yet',
                                    style: TextStyle(color: PulseColors.onSurfaceVariant),
                                  ),
                                ),
                              ],
                            )
                          : ListView.builder(
                              itemCount: items.length,
                              itemBuilder: (context, i) {
                                final item = items[i];
                                final title = item.displayTitle(me.id);
                                final avatar = item.displayAvatar(me.id);
                                final online = item.peers.any(
                                  (p) => chat.presenceMap[p.id] == 'online',
                                );
                                final typing =
                                    (chat.typingMap[item.conversation.id] ?? const []).isNotEmpty;
                                final preview = typing
                                    ? 'Typing…'
                                    : (item.lastMessage?.body.isNotEmpty == true
                                        ? item.lastMessage!.body
                                        : 'No messages yet');
                                final active = chat.activeId == item.conversation.id;
                                return InkWell(
                                  onTap: () => _openChat(item.conversation.id),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: active ? PulseColors.surfaceLow : null,
                                      border: Border(
                                        left: BorderSide(
                                          color: active ? PulseColors.primary : Colors.transparent,
                                          width: 4,
                                        ),
                                      ),
                                    ),
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                    child: Row(
                                      children: [
                                        PulseAvatar(
                                          name: title,
                                          url: avatar,
                                          online: online,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      '${item.membership.isPinned ? '📌 ' : ''}$title${item.membership.isMuted ? ' 🔇' : ''}',
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        fontWeight: FontWeight.w600,
                                                        fontSize: 15,
                                                      ),
                                                    ),
                                                  ),
                                                  if (item.conversation.type != 'direct')
                                                    Padding(
                                                      padding: const EdgeInsets.only(right: 6),
                                                      child: Icon(
                                                        item.conversation.type == 'broadcast'
                                                            ? Icons.campaign_outlined
                                                            : Icons.groups_outlined,
                                                        size: 14,
                                                        color: PulseColors.onSurfaceVariant,
                                                      ),
                                                    ),
                                                  Text(
                                                    _rel(item.conversation.lastMessageAt),
                                                    style: const TextStyle(
                                                      fontSize: 11,
                                                      color: PulseColors.onSurfaceVariant,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 4),
                                              Row(
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      preview,
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        fontSize: 13,
                                                        color: typing
                                                            ? PulseColors.primary
                                                            : PulseColors.onSurfaceVariant,
                                                      ),
                                                    ),
                                                  ),
                                                  if (item.membership.unreadCount > 0)
                                                    Container(
                                                      margin: const EdgeInsets.only(left: 8),
                                                      padding: const EdgeInsets.symmetric(
                                                        horizontal: 7,
                                                        vertical: 2,
                                                      ),
                                                      decoration: BoxDecoration(
                                                        color: PulseColors.primary,
                                                        borderRadius: BorderRadius.circular(999),
                                                      ),
                                                      child: Text(
                                                        '${item.membership.unreadCount}',
                                                        style: const TextStyle(
                                                          fontSize: 11,
                                                          color: Colors.white,
                                                          fontWeight: FontWeight.w600,
                                                        ),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  String _rel(String? iso) {
    if (iso == null || iso.isEmpty) return '';
    try {
      final d = DateTime.parse(iso).toLocal();
      final diff = DateTime.now().difference(d);
      if (diff.inMinutes < 1) return 'now';
      if (diff.inMinutes < 60) return '${diff.inMinutes}m';
      if (diff.inHours < 24) return '${diff.inHours}h';
      return DateFormat.MMMd().format(d);
    } catch (_) {
      return '';
    }
  }
}
