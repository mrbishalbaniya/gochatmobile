import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../models/models.dart';
import '../../../../providers/chat_provider.dart';
import '../../../../screens/chat_screen.dart';
import '../../../../theme/pulse_theme.dart';
import '../../../../widgets/common.dart';
import '../../data/groups_repository.dart';
import '../../domain/conversation_kind.dart';

class CreateGroupScreen extends StatefulWidget {
  const CreateGroupScreen({super.key});

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _search = TextEditingController();
  final _selected = <String, User>{};
  ConversationKind _kind = ConversationKind.group;
  List<User> _results = [];
  bool _searching = false;
  bool _creating = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _searchUsers(String q) async {
    if (q.trim().length < 2) {
      setState(() => _results = []);
      return;
    }
    setState(() => _searching = true);
    try {
      final users = await context.read<GroupsRepository>().searchUsers(q.trim());
      if (mounted) setState(() => _results = users);
    } catch (_) {
      if (mounted) setState(() => _results = []);
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _create() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Enter a group name');
      return;
    }
    setState(() {
      _creating = true;
      _error = null;
    });
    try {
      final repo = context.read<GroupsRepository>();
      final chat = context.read<ChatProvider>();
      final view = await repo.create(
        kind: _kind,
        title: title,
        description: _description.text.trim(),
        memberIds: _selected.keys.toList(),
      );
      await chat.loadConversations();
      await chat.openConversation(view.conversation.id);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => ChatScreen(conversationId: view.conversation.id)),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('New group'),
        actions: [
          TextButton(
            onPressed: _creating ? null : _create,
            child: _creating
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Create'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Type', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _KindChoice(
                selected: _kind == ConversationKind.group,
                icon: Icons.groups_outlined,
                label: 'Group',
                onTap: () => setState(() => _kind = ConversationKind.group),
              ),
              _KindChoice(
                selected: _kind == ConversationKind.channel,
                icon: Icons.campaign_outlined,
                label: 'Channel',
                onTap: () => setState(() => _kind = ConversationKind.channel),
              ),
              _KindChoice(
                selected: _kind == ConversationKind.broadcast,
                icon: Icons.cell_tower_outlined,
                label: 'Broadcast',
                onTap: () => setState(() => _kind = ConversationKind.broadcast),
              ),
              _KindChoice(
                selected: _kind == ConversationKind.privateGroup,
                icon: Icons.lock_outline,
                label: 'Private',
                onTap: () => setState(() => _kind = ConversationKind.privateGroup),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _kind.isReadOnlyForMembers
                ? 'Only admins can post. Members can read, react, and share.'
                : 'Everyone can chat, share media, and collaborate.',
            style: const TextStyle(fontSize: 12, color: PulseColors.onSurfaceVariant),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _title,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: _kind == ConversationKind.channel ? 'Channel name' : 'Group name',
              hintText: 'e.g. Product Design',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _description,
            maxLines: 3,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Description',
              hintText: 'What is this space about?',
              alignLabelWithHint: true,
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: const TextStyle(color: PulseColors.error)),
          ],
          const SizedBox(height: 24),
          Text('Add people', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          if (_selected.isNotEmpty)
            SizedBox(
              height: 84,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: _selected.values.map((u) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: Column(
                      children: [
                        Stack(
                          children: [
                            PulseAvatar(name: u.displayName, url: u.avatarUrl, size: 48),
                            Positioned(
                              right: -2,
                              top: -2,
                              child: InkWell(
                                onTap: () => setState(() => _selected.remove(u.id)),
                                child: const CircleAvatar(
                                  radius: 10,
                                  backgroundColor: PulseColors.error,
                                  child: Icon(Icons.close, size: 12, color: Colors.white),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        SizedBox(
                          width: 64,
                          child: Text(
                            u.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          TextField(
            controller: _search,
            onChanged: _searchUsers,
            decoration: const InputDecoration(
              hintText: 'Search by name or username',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 8),
          if (_searching)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else
            ..._results.map((u) {
              final selected = _selected.containsKey(u.id);
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: PulseAvatar(name: u.displayName, url: u.avatarUrl),
                title: Text(u.displayName),
                subtitle: Text('@${u.username}'),
                trailing: Icon(
                  selected ? Icons.check_circle : Icons.add_circle_outline,
                  color: selected ? PulseColors.primary : null,
                ),
                onTap: () {
                  setState(() {
                    if (selected) {
                      _selected.remove(u.id);
                    } else {
                      _selected[u.id] = u;
                    }
                  });
                },
              );
            }),
        ],
      ),
    );
  }
}

class _KindChoice extends StatelessWidget {
  const _KindChoice({
    required this.selected,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final bool selected;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      selected: selected,
      onSelected: (_) => onTap(),
      avatar: Icon(icon, size: 16),
      label: Text(label),
      selectedColor: PulseColors.primary.withValues(alpha: 0.18),
    );
  }
}
