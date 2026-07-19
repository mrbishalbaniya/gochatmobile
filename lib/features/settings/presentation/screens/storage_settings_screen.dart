import 'package:flutter/material.dart';

import '../../application/storage_manager.dart';
import '../widgets/settings_tiles.dart';

class StorageSettingsScreen extends StatefulWidget {
  const StorageSettingsScreen({super.key});

  @override
  State<StorageSettingsScreen> createState() => _StorageSettingsScreenState();
}

class _StorageSettingsScreenState extends State<StorageSettingsScreen> {
  final _manager = const StorageManager();
  StorageBreakdown? _data;
  bool _loading = true;
  bool _clearing = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    setState(() => _loading = true);
    final data = await _manager.measure();
    if (mounted) {
      setState(() {
        _data = data;
        _loading = false;
      });
    }
  }

  Future<void> _clear() async {
    setState(() => _clearing = true);
    await _manager.clearCache();
    await _refresh();
    if (mounted) {
      setState(() => _clearing = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Cache cleared')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    return Scaffold(
      appBar: AppBar(title: const Text('Storage & data')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (data != null) ...[
            SettingsGroupCard(
              children: [
                ListTile(
                  title: const Text('Estimated total'),
                  trailing: Text(data.totalLabel, style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
                ListTile(title: const Text('App support / cache'), trailing: Text(data.cacheLabel)),
                ListTile(title: const Text('Temporary files'), trailing: Text(data.tempLabel)),
              ],
            ),
            const SizedBox(height: 12),
            FilledButton.tonal(
              onPressed: _clearing ? null : _clear,
              child: _clearing
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Clear cache & temp media'),
            ),
            const SizedBox(height: 8),
            const Text(
              'Chat history stays on the server. This only removes local cached media and temp files.',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}
