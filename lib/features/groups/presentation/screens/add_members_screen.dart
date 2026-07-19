import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../models/models.dart';
import '../../../../theme/pulse_theme.dart';
import '../../../../widgets/common.dart';
import '../../data/groups_repository.dart';

class AddMembersScreen extends StatefulWidget {
  const AddMembersScreen({
    super.key,
    required this.conversationId,
    required this.existingIds,
  });

  final String conversationId;
  final Set<String> existingIds;

  @override
  State<AddMembersScreen> createState() => _AddMembersScreenState();
}

class _AddMembersScreenState extends State<AddMembersScreen> {
  final _query = TextEditingController();
  final _selected = <String, User>{};
  List<User> _results = [];
  bool _searching = false;
  bool _saving = false;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _search(String q) async {
    if (q.trim().length < 2) {
      setState(() => _results = []);
      return;
    }
    setState(() => _searching = true);
    try {
      final users = await context.read<GroupsRepository>().searchUsers(q.trim());
      if (!mounted) return;
      setState(() {
        _results = users.where((u) => !widget.existingIds.contains(u.id)).toList();
      });
    } catch (_) {
      if (mounted) setState(() => _results = []);
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _save() async {
    if (_selected.isEmpty) return;
    setState(() => _saving = true);
    try {
      await context.read<GroupsRepository>().addMembers(
            widget.conversationId,
            _selected.keys.toList(),
          );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add members'),
        actions: [
          TextButton(
            onPressed: _saving || _selected.isEmpty ? null : _save,
            child: _saving
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : Text('Add (${_selected.length})'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _query,
              onChanged: _search,
              decoration: const InputDecoration(
                hintText: 'Search people',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          if (_selected.isNotEmpty)
            SizedBox(
              height: 84,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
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
          Expanded(
            child: _searching
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    itemCount: _results.length,
                    itemBuilder: (context, i) {
                      final u = _results[i];
                      final selected = _selected.containsKey(u.id);
                      return ListTile(
                        leading: PulseAvatar(name: u.displayName, url: u.avatarUrl),
                        title: Text(u.displayName),
                        subtitle: Text('@${u.username}'),
                        trailing: Icon(
                          selected ? Icons.check_circle : Icons.circle_outlined,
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
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
