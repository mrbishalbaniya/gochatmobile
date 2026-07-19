import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_linkify/flutter_linkify.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../models/models.dart';
import '../../../../theme/pulse_theme.dart';
import '../../../../widgets/common.dart';
import '../../../settings/application/chat_prefs_controller.dart';
import '../../media/attachment_kind.dart';
import 'chat_media.dart';
import 'media_extras.dart';
import 'rich_media_cards.dart';
import 'voice_widgets.dart';

typedef MessageAction = void Function(String action);

class PremiumChatBubble extends StatelessWidget {
  const PremiumChatBubble({
    super.key,
    required this.view,
    required this.mine,
    required this.grouped,
    required this.selected,
    required this.selectionMode,
    this.replyPreview,
    this.senderName,
    this.senderRoleLabel,
    this.showAvatar = false,
    this.highlightQuery,
    this.highlighted = false,
    this.mentionHighlight = false,
    this.onLongPress,
    this.onTap,
    this.onDoubleTap,
    this.onSwipeReply,
    this.onRetry,
    this.onReplyTap,
  });

  final MessageView view;
  final bool mine;
  final bool grouped;
  final bool selected;
  final bool selectionMode;
  final MessageView? replyPreview;
  final String? senderName;
  final String? senderRoleLabel;
  final bool showAvatar;
  final String? highlightQuery;
  final bool highlighted;
  final bool mentionHighlight;
  final VoidCallback? onLongPress;
  final VoidCallback? onTap;
  final VoidCallback? onDoubleTap;
  final VoidCallback? onSwipeReply;
  final VoidCallback? onRetry;
  final VoidCallback? onReplyTap;

  @override
  Widget build(BuildContext context) {
    final chat = ChatColors.of(context);
    final scheme = Theme.of(context).colorScheme;
    final msg = view.message;
    final gone = view.isGone;
    final isEmojiOnly = !gone && _isEmojiOnly(msg.body);
    final maxW = MediaQuery.sizeOf(context).width * (MediaQuery.sizeOf(context).width > 700 ? 0.55 : 0.78);

    Widget bubble = Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxW),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          decoration: BoxDecoration(
            gradient: mine && !isEmojiOnly && !gone
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [chat.bubbleMineStart, chat.bubbleMineEnd],
                  )
                : null,
            color: highlighted || mentionHighlight
                ? scheme.primary.withValues(alpha: mentionHighlight ? 0.16 : 0.22)
                : (mine
                    ? (isEmojiOnly || gone ? (gone ? chat.bubbleTheirs.withValues(alpha: 0.5) : Colors.transparent) : null)
                    : (isEmojiOnly ? Colors.transparent : chat.bubbleTheirs)),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(20),
              topRight: const Radius.circular(20),
              bottomLeft: Radius.circular(mine ? 20 : (grouped ? 20 : 6)),
              bottomRight: Radius.circular(mine ? (grouped ? 20 : 6) : 20),
            ),
            border: Border.all(
              color: highlighted || mentionHighlight
                  ? scheme.primary.withValues(alpha: mentionHighlight ? 0.55 : 1)
                  : (mine || isEmojiOnly ? Colors.transparent : chat.bubbleTheirsBorder.withValues(alpha: 0.7)),
            ),
            boxShadow: mine && !isEmojiOnly && !gone
                ? [
                    BoxShadow(
                      color: chat.bubbleMineStart.withValues(alpha: 0.18),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isEmojiOnly ? 4 : 12,
              vertical: isEmojiOnly ? 2 : 8,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (msg.forwardedFrom != null && !gone)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.shortcut_rounded, size: 12, color: mine ? Colors.white70 : scheme.onSurfaceVariant),
                        const SizedBox(width: 4),
                        Text(
                          'Forwarded',
                          style: TextStyle(
                            fontSize: 11,
                            fontStyle: FontStyle.italic,
                            color: mine ? Colors.white70 : scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (senderName != null && !gone) ...[
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          senderName!,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: scheme.primary,
                          ),
                        ),
                      ),
                      if (senderRoleLabel != null &&
                          senderRoleLabel!.isNotEmpty &&
                          senderRoleLabel != 'member') ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                            color: scheme.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            senderRoleLabel!,
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: scheme.primary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                ],
                if (replyPreview != null && !gone)
                  GestureDetector(
                    onTap: onReplyTap,
                    child: _ReplyQuote(preview: replyPreview!, mine: mine),
                  ),
                if (gone)
                  Text(
                    'This message was deleted',
                    style: TextStyle(
                      fontStyle: FontStyle.italic,
                      color: mine ? Colors.white70 : scheme.onSurfaceVariant,
                    ),
                  )
                else ...[
                  if (_structuredBody(view) == null && msg.body.trim().isNotEmpty)
                    _BodyText(
                      body: msg.body,
                      mine: mine,
                      emojiOnly: isEmojiOnly,
                      highlight: highlightQuery,
                    ),
                  if (_structuredBody(view) != null) ...[
                    if (msg.body.trim().isNotEmpty && view.attachments.isEmpty) const SizedBox(height: 2),
                    _StructuredPreview(view: view, mine: mine),
                  ],
                  if (view.attachments.isNotEmpty) ...[
                    if (msg.body.trim().isNotEmpty && _structuredBody(view) == null) const SizedBox(height: 6),
                    _AttachmentPreview(attachments: view.attachments, mine: mine),
                  ],
                  if (_firstUrlInBody(msg.body) != null && view.attachments.isEmpty && _structuredBody(view) == null) ...[
                    const SizedBox(height: 6),
                    LinkPreviewCard(url: _firstUrlInBody(msg.body)!, mine: mine),
                  ],
                  if (view.reactions.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    _ReactionsRow(reactions: view.reactions),
                  ],
                ],
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (msg.isPinned && !gone)
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: Icon(Icons.push_pin_rounded, size: 12, color: mine ? Colors.white70 : scheme.primary),
                      ),
                    if (msg.isEdited && !gone)
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: Text(
                          msg.editedAt != null ? 'edited ${_formatTime(msg.editedAt!)}' : 'edited',
                          style: TextStyle(
                            fontSize: 10,
                            color: mine ? Colors.white70 : scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    Text(
                      _formatTime(msg.createdAt),
                      style: TextStyle(
                        fontSize: 10,
                        color: mine && !isEmojiOnly && !gone ? Colors.white70 : scheme.onSurfaceVariant,
                      ),
                    ),
                    if (mine && !gone) ...[
                      const SizedBox(width: 4),
                      GestureDetector(
                        onTap: msg.status == 'failed' ? onRetry : null,
                        child: Icon(
                          _statusIcon(msg.status),
                          size: 14,
                          color: msg.status == 'failed'
                              ? scheme.error
                              : (msg.status == 'read' || msg.status == 'seen')
                                  ? chat.readReceipt
                                  : (isEmojiOnly ? scheme.onSurfaceVariant : Colors.white70),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    bubble = Padding(
      padding: EdgeInsets.only(
        top: grouped ? 2 : 8,
        left: mine ? 40 : (showAvatar ? 0 : 8),
        right: mine ? 8 : 40,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: mine ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (showAvatar) ...[
            PulseAvatar(name: senderName ?? '?', size: 28),
            const SizedBox(width: 6),
          ],
          Flexible(child: bubble),
        ],
      ),
    );

    if (selected) {
      bubble = ColoredBox(color: chat.selectionBg, child: bubble);
    }

    final swipeEnabled = context.watch<ChatPrefsController>().swipeToReply;
    if (!swipeEnabled) {
      return GestureDetector(
        onTap: onTap,
        onDoubleTap: onDoubleTap,
        onLongPress: onLongPress,
        child: bubble,
      );
    }

    return Dismissible(
      key: ValueKey('swipe-${msg.id}'),
      direction: selectionMode ? DismissDirection.none : DismissDirection.startToEnd,
      confirmDismiss: (_) async {
        HapticFeedback.selectionClick();
        onSwipeReply?.call();
        return false;
      },
      background: Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Icon(Icons.reply_rounded, color: scheme.primary),
        ),
      ),
      child: GestureDetector(
        onTap: onTap,
        onDoubleTap: onDoubleTap,
        onLongPress: onLongPress,
        child: bubble,
      ),
    );
  }

  static bool _isEmojiOnly(String text) {
    final t = text.trim();
    if (t.isEmpty || t.length > 16) return false;
    final withoutEmoji = t.replaceAll(
      RegExp(
        r'(\u00a9|\u00ae|[\u2000-\u3300]|\ud83c[\ud000-\udfff]|\ud83d[\ud000-\udfff]|\ud83e[\ud000-\udfff]|\ufe0f|\u200d)',
      ),
      '',
    );
    return withoutEmoji.trim().isEmpty;
  }

  IconData _statusIcon(String status) {
    switch (status) {
      case 'sending':
      case 'pending':
        return Icons.schedule_rounded;
      case 'failed':
        return Icons.error_outline_rounded;
      case 'read':
      case 'seen':
      case 'delivered':
        return Icons.done_all_rounded;
      default:
        return Icons.done_rounded;
    }
  }

  String _formatTime(String iso) {
    try {
      return DateFormat.jm().format(DateTime.parse(iso).toLocal());
    } catch (_) {
      return '';
    }
  }
}

class _BodyText extends StatelessWidget {
  const _BodyText({
    required this.body,
    required this.mine,
    required this.emojiOnly,
    this.highlight,
  });

  final String body;
  final bool mine;
  final bool emojiOnly;
  final String? highlight;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final scale = context.watch<ChatPrefsController>().fontScale;
    if (emojiOnly) {
      return Text(body, style: TextStyle(fontSize: 40 * scale, height: 1.1));
    }
    final base = TextStyle(
      color: mine ? Colors.white : scheme.onSurface,
      fontSize: 15.5 * scale,
      height: 1.35,
    );
    final q = highlight?.trim();
    if (q != null && q.isNotEmpty) {
      final lower = body.toLowerCase();
      final qi = lower.indexOf(q.toLowerCase());
      if (qi >= 0) {
        return Text.rich(
          TextSpan(
            children: [
              TextSpan(text: body.substring(0, qi), style: base),
              TextSpan(
                text: body.substring(qi, qi + q.length),
                style: base.copyWith(
                  backgroundColor: Colors.amber.withValues(alpha: 0.45),
                  fontWeight: FontWeight.w700,
                ),
              ),
              TextSpan(text: body.substring(qi + q.length), style: base),
            ],
          ),
        );
      }
    }

    return Linkify(
      onOpen: (link) async {
        final uri = Uri.tryParse(link.url);
        if (uri != null) await launchUrl(uri, mode: LaunchMode.externalApplication);
      },
      text: body,
      style: base,
      linkStyle: base.copyWith(
        decoration: TextDecoration.underline,
        color: mine ? Colors.white : scheme.primary,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _ReplyQuote extends StatelessWidget {
  const _ReplyQuote({required this.preview, required this.mine});

  final MessageView preview;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: mine ? 0.18 : 0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border(
          left: BorderSide(color: mine ? Colors.white70 : Theme.of(context).colorScheme.primary, width: 3),
        ),
      ),
      child: Text(
        preview.isGone
            ? 'Original message was deleted'
            : (preview.message.body.isEmpty ? 'Message' : preview.message.body),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          fontStyle: preview.isGone ? FontStyle.italic : FontStyle.normal,
          color: mine ? Colors.white70 : Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _ReactionsRow extends StatelessWidget {
  const _ReactionsRow({required this.reactions});

  final List<Map<String, dynamic>> reactions;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: reactions.map((r) {
        final emoji = (r['emoji'] as String?) ?? '👍';
        final count = (r['count'] as num?)?.toInt() ?? 1;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.4)),
          ),
          child: Text('$emoji ${count > 1 ? count : ''}'.trim(), style: const TextStyle(fontSize: 12)),
        );
      }).toList(),
    );
  }
}

Map<String, dynamic>? _structuredBody(MessageView view) {
  final t = view.message.type.toLowerCase();
  if (t == 'location' || t == 'contact' || t == 'poll') {
    return tryDecodeStructured(view.message.body) ?? {'raw': view.message.body, 'type': t};
  }
  return tryDecodeStructured(view.message.body);
}

String? _firstUrlInBody(String body) {
  final m = RegExp(r'https?://[^\s]+').firstMatch(body);
  return m?.group(0);
}

class _StructuredPreview extends StatelessWidget {
  const _StructuredPreview({required this.view, required this.mine});

  final MessageView view;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final data = _structuredBody(view);
    if (data == null) return const SizedBox.shrink();
    final type = (view.message.type).toLowerCase();
    if (type == 'location' || data['lat'] != null) {
      final lat = (data['lat'] as num?)?.toDouble() ?? 0;
      final lng = (data['lng'] as num?)?.toDouble() ?? 0;
      return LocationMessageCard(
        lat: lat,
        lng: lng,
        mine: mine,
        label: data['label'] as String?,
        live: data['live'] == true,
      );
    }
    if (type == 'contact' || (data['name'] != null && data['options'] == null && data['lat'] == null && data['question'] == null)) {
      return ContactMessageCard(
        name: (data['name'] as String?) ?? 'Contact',
        phone: data['phone'] as String?,
        mine: mine,
      );
    }
    if (type == 'poll' || data['question'] != null) {
      final opts = (data['options'] as List?)?.map((e) => '$e').toList() ?? const <String>[];
      return PollMessageCard(question: (data['question'] as String?) ?? 'Poll', options: opts, mine: mine);
    }
    return const SizedBox.shrink();
  }
}

class _AttachmentPreview extends StatelessWidget {
  const _AttachmentPreview({required this.attachments, required this.mine});

  final List<Map<String, dynamic>> attachments;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final imageUrls = <String>[];
    for (final a in attachments) {
      final mime = ((a['mimeType'] as String?) ?? '').toLowerCase();
      final url = a['url'] as String?;
      if (url == null) continue;
      final kind = kindFromMime(mime, fileName: (a['fileName'] as String?) ?? url);
      if (kind == AttachmentKind.image || kind == AttachmentKind.gif) {
        imageUrls.add(url);
      }
    }

    if (imageUrls.length > 1) {
      return _ImageGrid(urls: imageUrls, mine: mine);
    }

    if (attachments.length > 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final a in attachments) ...[
            _single(context, a),
            const SizedBox(height: 6),
          ],
        ],
      );
    }

    return _single(context, attachments.first);
  }

  Widget _single(BuildContext context, Map<String, dynamic> first) {
    final mime = ((first['mimeType'] as String?) ?? (first['type'] as String?) ?? 'file').toLowerCase();
    final name = (first['fileName'] as String?) ?? (first['name'] as String?) ?? 'Attachment';
    final url = first['url'] as String?;
    final durationMs = (first['durationMs'] as num?)?.toInt();
    final waveform = first['waveform'] as String? ?? first['waveForm'] as String?;
    final sizeBytes = (first['size'] as num?)?.toInt() ?? (first['sizeBytes'] as num?)?.toInt();
    final kind = kindFromMime(mime, fileName: name);

    if (url != null && (kind == AttachmentKind.audio || kind == AttachmentKind.voice || mime.startsWith('audio'))) {
      return VoiceNotePlayer(url: url, mine: mine, durationMs: durationMs, waveform: waveform);
    }

    if (url != null && (kind == AttachmentKind.image || kind == AttachmentKind.gif)) {
      return GestureDetector(
        onTap: () => openImageGallery(context, urls: [url]),
        child: ChatCachedImage(
          url: url,
          height: 220,
          width: double.infinity,
          borderRadius: BorderRadius.circular(12),
          heroTag: 'msg-img-$url',
        ),
      );
    }

    if (url != null && kind == AttachmentKind.video) {
      return VideoMessageBubble(url: url, mine: mine, thumbnailUrl: first['thumbnailUrl'] as String?);
    }

    if (url != null) {
      return DocumentMessageCard(name: name, mime: mime, url: url, mine: mine, sizeBytes: sizeBytes);
    }

    return DocumentMessageCard(name: name, mime: mime, url: '', mine: mine, sizeBytes: sizeBytes);
  }
}

class _ImageGrid extends StatelessWidget {
  const _ImageGrid({required this.urls, required this.mine});

  final List<String> urls;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final count = urls.length.clamp(1, 4);
    return SizedBox(
      height: 220,
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        itemCount: count,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: count == 1 ? 1 : 2,
          mainAxisSpacing: 4,
          crossAxisSpacing: 4,
        ),
        itemBuilder: (context, i) {
          return GestureDetector(
            onTap: () => openImageGallery(context, urls: urls, initialIndex: i),
            child: ChatCachedImage(
              url: urls[i],
              borderRadius: BorderRadius.circular(10),
              heroTag: 'grid-${urls[i]}-$i',
            ),
          );
        },
      ),
    );
  }
}
