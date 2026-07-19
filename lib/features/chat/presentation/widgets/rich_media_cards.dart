import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

import '../../domain/media_url.dart';
import '../../media/attachment_kind.dart';
import 'attachment_panel.dart';
import 'chat_media.dart';

class DocumentMessageCard extends StatelessWidget {
  const DocumentMessageCard({
    super.key,
    required this.name,
    required this.mime,
    required this.url,
    required this.mine,
    this.sizeBytes,
  });

  final String name;
  final String mime;
  final String url;
  final bool mine;
  final int? sizeBytes;

  @override
  Widget build(BuildContext context) {
    final kind = kindFromMime(mime, fileName: name);
    final fg = mine ? Colors.white : Theme.of(context).colorScheme.onSurface;
    final resolved = url.isEmpty ? '' : mediaAbsoluteUrl(url);

    return Semantics(
      label: 'Document $name',
      child: Container(
        width: 240,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: mine ? 0.16 : 0.05),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(iconForKind(kind), color: fg),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: fg, fontWeight: FontWeight.w600)),
                      Text(
                        [
                          kind.label,
                          if (sizeBytes != null) MediaValidation.formatBytes(sizeBytes!),
                        ].join(' · '),
                        style: TextStyle(fontSize: 11, color: fg.withValues(alpha: 0.75)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (resolved.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  TextButton(
                    onPressed: () async {
                      final uri = Uri.tryParse(resolved);
                      if (uri != null) await launchUrl(uri, mode: LaunchMode.externalApplication);
                    },
                    child: Text('Open', style: TextStyle(color: fg)),
                  ),
                  TextButton(
                    onPressed: () => SharePlus.instance.share(ShareParams(text: resolved)),
                    child: Text('Share', style: TextStyle(color: fg)),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class VideoMessageBubble extends StatefulWidget {
  const VideoMessageBubble({super.key, required this.url, required this.mine, this.thumbnailUrl});

  final String url;
  final bool mine;
  final String? thumbnailUrl;

  @override
  State<VideoMessageBubble> createState() => _VideoMessageBubbleState();
}

class _VideoMessageBubbleState extends State<VideoMessageBubble> {
  VideoPlayerController? _c;
  bool _ready = false;
  bool _playing = false;
  double _speed = 1;

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  Future<void> _ensure() async {
    if (_c != null) return;
    final c = VideoPlayerController.networkUrl(Uri.parse(mediaAbsoluteUrl(widget.url)));
    _c = c;
    await c.initialize();
    if (!mounted) return;
    setState(() => _ready = true);
  }

  @override
  Widget build(BuildContext context) {
    final duration = _ready && _c != null ? _c!.value.duration : Duration.zero;
    return Semantics(
      label: 'Video message',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: 240,
          height: 180,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (_ready && _c != null)
                FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: _c!.value.size.width,
                    height: _c!.value.size.height,
                    child: VideoPlayer(_c!),
                  ),
                )
              else if (widget.thumbnailUrl != null)
                ChatCachedImage(url: widget.thumbnailUrl!, fit: BoxFit.cover)
              else
                const ColoredBox(color: Colors.black87),
              Center(
                child: Material(
                  color: Colors.black54,
                  shape: const CircleBorder(),
                  child: IconButton(
                    tooltip: _playing ? 'Pause' : 'Play',
                    icon: Icon(_playing ? Icons.pause_rounded : Icons.play_arrow_rounded, color: Colors.white),
                    onPressed: () async {
                      await _ensure();
                      final c = _c;
                      if (c == null) return;
                      if (c.value.isPlaying) {
                        await c.pause();
                        setState(() => _playing = false);
                      } else {
                        await c.setPlaybackSpeed(_speed);
                        await c.play();
                        setState(() => _playing = true);
                      }
                    },
                  ),
                ),
              ),
              if (_ready && _c != null)
                Positioned(
                  left: 8,
                  right: 8,
                  bottom: 8,
                  child: Column(
                    children: [
                      VideoProgressIndicator(_c!, allowScrubbing: true, colors: const VideoProgressColors(playedColor: Colors.white)),
                      Row(
                        children: [
                          Text(
                            _fmt(duration),
                            style: const TextStyle(color: Colors.white70, fontSize: 11),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () async {
                              setState(() => _speed = _speed >= 2 ? 1 : _speed + 0.5);
                              await _c?.setPlaybackSpeed(_speed);
                            },
                            child: Text('${_speed}x', style: const TextStyle(color: Colors.white, fontSize: 12)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}

class LocationMessageCard extends StatelessWidget {
  const LocationMessageCard({
    super.key,
    required this.lat,
    required this.lng,
    required this.mine,
    this.label,
    this.live = false,
  });

  final double lat;
  final double lng;
  final bool mine;
  final String? label;
  final bool live;

  @override
  Widget build(BuildContext context) {
    final fg = mine ? Colors.white : Theme.of(context).colorScheme.onSurface;
    final maps = Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng');
    return Semantics(
      label: live ? 'Live location' : 'Shared location',
      child: Container(
        width: 230,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: mine ? 0.16 : 0.05),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(live ? Icons.my_location_rounded : Icons.location_on_rounded, color: fg),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    live ? 'Live location' : (label ?? 'Shared location'),
                    style: TextStyle(color: fg, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text('${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}', style: TextStyle(color: fg.withValues(alpha: 0.8), fontSize: 12)),
            TextButton(
              onPressed: () => launchUrl(maps, mode: LaunchMode.externalApplication),
              child: Text('Open in Maps', style: TextStyle(color: fg)),
            ),
          ],
        ),
      ),
    );
  }
}

class ContactMessageCard extends StatelessWidget {
  const ContactMessageCard({
    super.key,
    required this.name,
    required this.mine,
    this.phone,
  });

  final String name;
  final String? phone;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final fg = mine ? Colors.white : Theme.of(context).colorScheme.onSurface;
    return Semantics(
      label: 'Contact $name',
      child: Container(
        width: 220,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: mine ? 0.16 : 0.05),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?')),
                const SizedBox(width: 10),
                Expanded(child: Text(name, style: TextStyle(color: fg, fontWeight: FontWeight.w700))),
              ],
            ),
            if (phone != null) ...[
              const SizedBox(height: 6),
              Text(phone!, style: TextStyle(color: fg.withValues(alpha: 0.8))),
              TextButton(
                onPressed: () => launchUrl(Uri.parse('tel:$phone')),
                child: Text('Call', style: TextStyle(color: fg)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class PollMessageCard extends StatelessWidget {
  const PollMessageCard({
    super.key,
    required this.question,
    required this.options,
    required this.mine,
  });

  final String question;
  final List<String> options;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final fg = mine ? Colors.white : Theme.of(context).colorScheme.onSurface;
    return Semantics(
      label: 'Poll $question',
      child: Container(
        width: 240,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: mine ? 0.16 : 0.05),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(question, style: TextStyle(color: fg, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            ...options.map(
              (o) => Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: fg.withValues(alpha: 0.35)),
                ),
                child: Text(o, style: TextStyle(color: fg)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class LinkPreviewCard extends StatelessWidget {
  const LinkPreviewCard({
    super.key,
    required this.url,
    required this.mine,
  });

  final String url;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(url);
    final host = uri?.host ?? url;
    final fg = mine ? Colors.white : Theme.of(context).colorScheme.onSurface;
    return InkWell(
      onTap: () {
        if (uri != null) launchUrl(uri, mode: LaunchMode.externalApplication);
      },
      child: Container(
        width: 240,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: mine ? 0.16 : 0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border(left: BorderSide(color: mine ? Colors.white70 : Theme.of(context).colorScheme.primary, width: 3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(host, style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: 13)),
            Text(url, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: fg.withValues(alpha: 0.75), fontSize: 11)),
          ],
        ),
      ),
    );
  }
}
