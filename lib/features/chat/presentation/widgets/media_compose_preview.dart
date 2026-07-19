import 'dart:io';

import 'package:flutter/material.dart';

import '../../media/attachment_kind.dart';
import '../../media/media_upload_item.dart';
import 'attachment_panel.dart';

/// Horizontal strip of pending compose attachments with caption + remove.
class MediaComposePreview extends StatelessWidget {
  const MediaComposePreview({
    super.key,
    required this.items,
    required this.onRemove,
    required this.onCaptionChanged,
    required this.onClear,
  });

  final List<ComposeAttachment> items;
  final ValueChanged<String> onRemove;
  final void Function(String id, String caption) onCaptionChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;

    return Material(
      color: scheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 4, 0),
            child: Row(
              children: [
                Text(
                  '${items.length} attachment${items.length == 1 ? '' : 's'}',
                  style: TextStyle(fontWeight: FontWeight.w700, color: scheme.onSurface),
                ),
                const Spacer(),
                TextButton(onPressed: onClear, child: const Text('Clear')),
              ],
            ),
          ),
          SizedBox(
            height: 108,
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              scrollDirection: Axis.horizontal,
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, i) {
                final item = items[i];
                return SizedBox(
                  width: 96,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: _thumb(item),
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: Material(
                          color: Colors.black54,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => onRemove(item.id),
                            child: const Padding(
                              padding: EdgeInsets.all(4),
                              child: Icon(Icons.close, size: 14, color: Colors.white),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 4,
                        right: 4,
                        bottom: 4,
                        child: Text(
                          item.kind.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          if (items.length == 1)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: TextField(
                onChanged: (v) => onCaptionChanged(items.first.id, v),
                decoration: const InputDecoration(
                  hintText: 'Add a caption…',
                  isDense: true,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _thumb(ComposeAttachment item) {
    if (item.kind == AttachmentKind.image || item.kind == AttachmentKind.gif) {
      return Image.file(File(item.file.path), fit: BoxFit.cover);
    }
    if (item.kind == AttachmentKind.video) {
      return ColoredBox(
        color: Colors.black87,
        child: Center(child: Icon(iconForKind(item.kind), color: Colors.white, size: 32)),
      );
    }
    return ColoredBox(
      color: Colors.black26,
      child: Center(child: Icon(iconForKind(item.kind), size: 32)),
    );
  }
}

class UploadQueueBanner extends StatelessWidget {
  const UploadQueueBanner({
    super.key,
    required this.items,
    required this.onRetry,
    required this.onCancel,
  });

  final List<MediaUploadItem> items;
  final ValueChanged<String> onRetry;
  final ValueChanged<String> onCancel;

  @override
  Widget build(BuildContext context) {
    final active = items.where((e) => e.status == MediaUploadStatus.uploading || e.status == MediaUploadStatus.queued || e.status == MediaUploadStatus.failed).toList();
    if (active.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final uploading = active.where((e) => e.status == MediaUploadStatus.uploading || e.status == MediaUploadStatus.queued).length;
    final failed = active.where((e) => e.status == MediaUploadStatus.failed).length;

    return Material(
      color: scheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          children: [
            Row(
              children: [
                if (uploading > 0) ...[
                  const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                  const SizedBox(width: 10),
                  Text('Uploading $uploading file${uploading == 1 ? '' : 's'}…'),
                ] else
                  Text('$failed upload${failed == 1 ? '' : 's'} failed', style: TextStyle(color: scheme.error)),
              ],
            ),
            ...active.take(3).map((item) {
              return Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.fileName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                          if (item.status == MediaUploadStatus.uploading || item.status == MediaUploadStatus.queued)
                            LinearProgressIndicator(value: item.progress <= 0 ? null : item.progress),
                          if (item.error != null)
                            Text(item.error!, style: TextStyle(fontSize: 11, color: scheme.error)),
                        ],
                      ),
                    ),
                    if (item.status == MediaUploadStatus.failed)
                      IconButton(icon: const Icon(Icons.refresh), onPressed: () => onRetry(item.id)),
                    IconButton(icon: const Icon(Icons.close), onPressed: () => onCancel(item.id)),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
