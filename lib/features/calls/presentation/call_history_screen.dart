import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../providers/auth_provider.dart';
import '../../../providers/call_provider.dart';
import '../../../theme/pulse_theme.dart';
import '../domain/call_history.dart';

class CallHistoryScreen extends StatefulWidget {
  const CallHistoryScreen({super.key});

  @override
  State<CallHistoryScreen> createState() => _CallHistoryScreenState();
}

class _CallHistoryScreenState extends State<CallHistoryScreen> {
  String _filter = 'all'; // all | missed | video | audio
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CallProvider>().loadHistory();
    });
  }

  @override
  Widget build(BuildContext context) {
    final calls = context.watch<CallProvider>();
    final me = context.watch<AuthProvider>().user?.id ?? '';
    var items = List<CallRecord>.from(calls.history);

    if (_filter == 'missed') {
      items = items.where((e) => e.isMissed).toList();
    } else if (_filter == 'video') {
      items = items.where((e) => e.isVideo).toList();
    } else if (_filter == 'audio') {
      items = items.where((e) => !e.isVideo).toList();
    }
    if (_query.trim().isNotEmpty) {
      final q = _query.toLowerCase();
      items = items.where((e) => e.id.toLowerCase().contains(q) || e.status.toLowerCase().contains(q)).toList();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Call history'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => context.read<CallProvider>().loadHistory(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(
                hintText: 'Search calls…',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                for (final f in [('all', 'All'), ('missed', 'Missed'), ('video', 'Video'), ('audio', 'Voice')])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      selected: _filter == f.$1,
                      label: Text(f.$2),
                      onSelected: (_) => setState(() => _filter = f.$1),
                    ),
                  ),
              ],
            ),
          ),
          if (calls.loadingHistory)
            const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Text(
                      calls.loadingHistory ? 'Loading…' : 'No calls yet',
                      style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                  )
                : ListView.separated(
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final r = items[i];
                      final dir = r.direction(me);
                      IconData icon;
                      Color color;
                      switch (dir) {
                        case 'missed':
                          icon = Icons.call_missed_outgoing_rounded;
                          color = Colors.redAccent;
                        case 'outgoing':
                          icon = Icons.call_made_rounded;
                          color = Colors.green;
                        default:
                          icon = Icons.call_received_rounded;
                          color = PulseColors.primary;
                      }
                      final when = r.endedAt ?? r.startedAt;
                      String whenLabel = '';
                      if (when != null) {
                        try {
                          whenLabel = DateFormat.yMMMd().add_jm().format(DateTime.parse(when).toLocal());
                        } catch (_) {
                          whenLabel = when;
                        }
                      }
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: color.withValues(alpha: 0.15),
                          child: Icon(r.isVideo ? Icons.videocam_rounded : icon, color: color),
                        ),
                        title: Text(
                          dir == 'missed' ? 'Missed ${r.isVideo ? 'video' : 'voice'} call' : '${dir[0].toUpperCase()}${dir.substring(1)} ${r.isVideo ? 'video' : 'voice'}',
                        ),
                        subtitle: Text([
                          r.status,
                          if (r.durationSec > 0) _fmt(r.durationSec),
                          if (whenLabel.isNotEmpty) whenLabel,
                        ].join(' · ')),
                        trailing: r.isGroup ? const Icon(Icons.groups_rounded) : null,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  String _fmt(int sec) {
    final m = sec ~/ 60;
    final s = sec % 60;
    return '${m}m ${s.toString().padLeft(2, '0')}s';
  }
}
