import 'package:flutter/material.dart';

import '../../../../models/models.dart';
import '../../media/attachment_kind.dart';
import '../widgets/attachment_panel.dart';
import '../widgets/chat_media.dart';

/// Shared media explorer for a conversation (images / videos / docs / links / audio).
class SharedMediaScreen extends StatefulWidget {
  const SharedMediaScreen({super.key, required this.messages, required this.title});

  final List<MessageView> messages;
  final String title;

  @override
  State<SharedMediaScreen> createState() => _SharedMediaScreenState();
}

enum _MediaTab { images, videos, docs, audio, links, gifs }

class _SharedMediaScreenState extends State<SharedMediaScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  bool _grid = true;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: _MediaTab.values.length, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  bool _matchesKind(AttachmentKind kind, _MediaTab tab) {
    switch (tab) {
      case _MediaTab.images:
        return kind == AttachmentKind.image;
      case _MediaTab.videos:
        return kind == AttachmentKind.video;
      case _MediaTab.docs:
        return kind == AttachmentKind.document ||
            kind == AttachmentKind.pdf ||
            kind == AttachmentKind.zip ||
            kind == AttachmentKind.apk;
      case _MediaTab.audio:
        return kind == AttachmentKind.audio || kind == AttachmentKind.voice;
      case _MediaTab.gifs:
        return kind == AttachmentKind.gif;
      case _MediaTab.links:
        return false;
    }
  }

  List<_MediaEntry> _entries(_MediaTab tab) {
    final q = _query.trim().toLowerCase();
    final out = <_MediaEntry>[];
    for (final m in widget.messages) {
      if (m.isGone) continue;
      if (tab == _MediaTab.links) {
        final body = m.message.body;
        final match = RegExp(r'https?://[^\s]+').firstMatch(body);
        if (match != null) {
          final url = match.group(0)!;
          if (q.isNotEmpty && !url.toLowerCase().contains(q)) continue;
          out.add(_MediaEntry(kind: AttachmentKind.unknown, url: url, name: url, message: m));
        }
        continue;
      }
      for (final a in m.attachments) {
        final url = a['url'] as String?;
        if (url == null) continue;
        final mime = (a['mimeType'] as String?) ?? '';
        final name = (a['fileName'] as String?) ?? 'file';
        final kind = kindFromMime(mime, fileName: name);
        if (!_matchesKind(kind, tab)) continue;
        if (q.isNotEmpty && !name.toLowerCase().contains(q) && !url.toLowerCase().contains(q)) continue;
        out.add(_MediaEntry(kind: kind, url: url, name: name, message: m, thumb: a['thumbnailUrl'] as String?));
      }
    }
    out.sort((a, b) => b.message.message.createdAt.compareTo(a.message.message.createdAt));
    return out;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            tooltip: _grid ? 'List' : 'Grid',
            onPressed: () => setState(() => _grid = !_grid),
            icon: Icon(_grid ? Icons.view_list_rounded : Icons.grid_view_rounded),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(96),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                child: TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: const InputDecoration(
                    hintText: 'Search media…',
                    prefixIcon: Icon(Icons.search),
                    isDense: true,
                  ),
                ),
              ),
              TabBar(
                controller: _tabs,
                isScrollable: true,
                tabs: const [
                  Tab(text: 'Images'),
                  Tab(text: 'Videos'),
                  Tab(text: 'Docs'),
                  Tab(text: 'Audio'),
                  Tab(text: 'Links'),
                  Tab(text: 'GIFs'),
                ],
              ),
            ],
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          for (final tab in _MediaTab.values) _build(_entries(tab), links: tab == _MediaTab.links),
        ],
      ),
    );
  }

  Widget _build(List<_MediaEntry> items, {bool links = false}) {
    if (items.isEmpty) {
      return const Center(child: Text('Nothing here yet'));
    }
    if (links || !_grid) {
      return ListView.separated(
        itemCount: items.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, i) {
          final e = items[i];
          return ListTile(
            leading: Icon(iconForKind(e.kind)),
            title: Text(e.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(e.message.message.createdAt),
            onTap: () {
              if (e.kind == AttachmentKind.image || e.kind == AttachmentKind.gif) {
                openImageGallery(context, urls: [e.url]);
              }
            },
          );
        },
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 4,
        crossAxisSpacing: 4,
      ),
      itemBuilder: (context, i) {
        final e = items[i];
        if (e.kind == AttachmentKind.image || e.kind == AttachmentKind.gif || e.kind == AttachmentKind.video) {
          return GestureDetector(
            onTap: () => openImageGallery(
              context,
              urls: items.map((x) => x.url).toList(),
              initialIndex: i,
            ),
            child: ChatCachedImage(url: e.thumb ?? e.url, fit: BoxFit.cover),
          );
        }
        return ColoredBox(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: Center(child: Icon(iconForKind(e.kind))),
        );
      },
    );
  }
}

class _MediaEntry {
  _MediaEntry({
    required this.kind,
    required this.url,
    required this.name,
    required this.message,
    this.thumb,
  });

  final AttachmentKind kind;
  final String url;
  final String name;
  final MessageView message;
  final String? thumb;
}
