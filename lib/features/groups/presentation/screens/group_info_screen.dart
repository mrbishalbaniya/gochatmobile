import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../models/models.dart';
import '../../../../providers/auth_provider.dart';
import '../../../../providers/chat_provider.dart';
import '../../../../theme/pulse_theme.dart';
import '../../../../widgets/common.dart';
import '../../data/groups_repository.dart';
import '../../domain/group_models.dart';
import '../../domain/member_role.dart';
import '../widgets/conversation_kind_chip.dart';
import '../widgets/role_badge.dart';
import 'add_members_screen.dart';

class GroupInfoScreen extends StatefulWidget {
  const GroupInfoScreen({super.key, required this.conversationId});

  final String conversationId;

  @override
  State<GroupInfoScreen> createState() => _GroupInfoScreenState();
}

class _GroupInfoScreenState extends State<GroupInfoScreen> {
  ConversationView? _view;
  bool _loading = true;
  String? _error;
  String _memberQuery = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repo = context.read<GroupsRepository>();
      final view = await repo.get(widget.conversationId);
      if (mounted) setState(() => _view = view);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = context.watch<AuthProvider>().user!;
    final chat = context.watch<ChatProvider>();

    if (_loading && _view == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_error != null && _view == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(_error!)),
      );
    }

    final view = _view!;
    final snap = GroupSnapshot(view);
    final title = view.displayTitle(me.id);
    final perms = snap.permissions;
    final members = snap.membersResolved(me: me).where((m) {
      if (_memberQuery.trim().isEmpty) return true;
      final q = _memberQuery.toLowerCase();
      return m.user.displayName.toLowerCase().contains(q) ||
          m.user.username.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 180,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(title, style: const TextStyle(fontSize: 16)),
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF0F766E), Color(0xFF134E4A)],
                  ),
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 28),
                      PulseAvatar(name: title, url: view.displayAvatar(me.id), size: 72),
                      const SizedBox(height: 10),
                      ConversationKindChip(kind: snap.kind),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              if (perms.canAddMembers)
                IconButton(
                  tooltip: 'Add members',
                  icon: const Icon(Icons.person_add_alt_1_outlined),
                  onPressed: () async {
                    final added = await Navigator.of(context).push<bool>(
                      MaterialPageRoute(
                        builder: (_) => AddMembersScreen(
                          conversationId: widget.conversationId,
                          existingIds: {
                            ...view.members.map((m) => m.userId),
                            ...view.peers.map((p) => p.id),
                            me.id,
                          },
                        ),
                      ),
                    );
                    if (added == true) await _load();
                  },
                ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if ((view.conversation.description ?? '').isNotEmpty) ...[
                    Text(view.conversation.description!, style: const TextStyle(height: 1.35)),
                    const SizedBox(height: 12),
                  ],
                  Text(
                    '${snap.memberCount} members · ${snap.myRole.label}',
                    style: const TextStyle(color: PulseColors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Column(
                      children: [
                        SwitchListTile(
                          title: const Text('Mute notifications'),
                          value: view.membership.isMuted,
                          onChanged: (v) async {
                            await context.read<GroupsRepository>().mute(widget.conversationId, v);
                            await chat.loadConversations();
                            await _load();
                          },
                        ),
                        SwitchListTile(
                          title: const Text('Pin in inbox'),
                          value: view.membership.isPinned,
                          onChanged: (v) async {
                            await context.read<GroupsRepository>().pinInInbox(widget.conversationId, v);
                            await chat.loadConversations();
                            await _load();
                          },
                        ),
                        SwitchListTile(
                          title: const Text('Archive'),
                          value: view.membership.isArchived,
                          onChanged: (v) async {
                            await context.read<GroupsRepository>().archive(widget.conversationId, v);
                            await chat.loadConversations();
                            await _load();
                          },
                        ),
                        ListTile(
                          leading: const Icon(Icons.link_outlined),
                          title: const Text('Invite link'),
                          subtitle: const Text('Share a join code (expires in 7 days)'),
                          onTap: () async {
                            final invite = context.read<GroupsRepository>().draftInvite(widget.conversationId);
                            await Clipboard.setData(ClipboardData(text: invite.deepLink));
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Copied ${invite.deepLink}')),
                              );
                            }
                          },
                        ),
                        ListTile(
                          leading: const Icon(Icons.qr_code_2_outlined),
                          title: const Text('QR invite'),
                          subtitle: Text(context.read<GroupsRepository>().draftInvite(widget.conversationId).code),
                        ),
                        if (snap.kind.isReadOnlyForMembers)
                          const ListTile(
                            leading: Icon(Icons.campaign_outlined),
                            title: Text('Announcement mode'),
                            subtitle: Text('Only admins can post in this channel'),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text('Members', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  TextField(
                    onChanged: (v) => setState(() => _memberQuery = v),
                    decoration: const InputDecoration(
                      hintText: 'Search members',
                      prefixIcon: Icon(Icons.search),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, i) {
                final m = members[i];
                final online = chat.presenceMap[m.user.id] == 'online';
                return ListTile(
                  leading: PulseAvatar(
                    name: m.user.displayName.isNotEmpty ? m.user.displayName : m.user.username,
                    url: m.user.avatarUrl,
                    online: online,
                  ),
                  title: Row(
                    children: [
                      Flexible(
                        child: Text(
                          m.user.displayName.isNotEmpty ? m.user.displayName : m.user.username,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      RoleBadge(role: m.role, compact: true),
                    ],
                  ),
                  subtitle: Text('@${m.user.username}'),
                  trailing: m.role == MemberRole.owner
                      ? const Icon(Icons.star_rounded, color: Color(0xFFD97706), size: 18)
                      : null,
                );
              },
              childCount: members.length,
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }
}
