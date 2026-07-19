import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../models/models.dart';
import '../../../../theme/pulse_theme.dart';
import '../../../settings/application/chat_prefs_controller.dart';

class ChatComposer extends StatelessWidget {
  const ChatComposer({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onSend,
    required this.hasText,
    this.replyTo,
    this.editing,
    this.onCancelContext,
    this.onAttach,
    this.onEmoji,
    this.onCamera,
    this.onVoiceStart,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final VoidCallback onSend;
  final bool hasText;
  final MessageView? replyTo;
  final MessageView? editing;
  final VoidCallback? onCancelContext;
  final VoidCallback? onAttach;
  final VoidCallback? onEmoji;
  final VoidCallback? onCamera;
  final VoidCallback? onVoiceStart;

  @override
  Widget build(BuildContext context) {
    final chat = ChatColors.of(context);
    final scheme = Theme.of(context).colorScheme;
    final enterToSend = context.watch<ChatPrefsController>().enterToSend;
    final contextBanner = editing != null || replyTo != null;

    return Material(
      color: chat.composerBg,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Divider(height: 1, color: scheme.outline.withValues(alpha: 0.4)),
            if (contextBanner)
              _ContextBanner(
                editing: editing != null,
                preview: (editing ?? replyTo)!.message.body,
                onCancel: onCancelContext,
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  IconButton(
                    tooltip: 'Attach',
                    onPressed: onAttach,
                    icon: Icon(Icons.add_circle_outline_rounded, color: scheme.onSurfaceVariant),
                  ),
                  Expanded(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 160),
                      child: TextField(
                        controller: controller,
                        focusNode: focusNode,
                        onChanged: onChanged,
                        onSubmitted: enterToSend ? (_) => onSend() : null,
                        minLines: 1,
                        maxLines: 8,
                        textCapitalization: TextCapitalization.sentences,
                        keyboardType: TextInputType.multiline,
                        textInputAction: enterToSend ? TextInputAction.send : TextInputAction.newline,
                        decoration: InputDecoration(
                          hintText: editing != null ? 'Edit message…' : 'Message',
                          filled: true,
                          fillColor: chat.composerField,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          prefixIcon: IconButton(
                            tooltip: 'Emoji',
                            onPressed: onEmoji,
                            icon: Icon(Icons.emoji_emotions_outlined, color: scheme.onSurfaceVariant),
                          ),
                          suffixIcon: hasText
                              ? null
                              : IconButton(
                                  tooltip: 'Camera',
                                  onPressed: onCamera,
                                  icon: Icon(Icons.photo_camera_outlined, color: scheme.onSurfaceVariant),
                                ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide(color: scheme.outline.withValues(alpha: 0.5)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide(color: scheme.outline.withValues(alpha: 0.5)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide(color: scheme.primary.withValues(alpha: 0.8)),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
                    child: hasText || editing != null
                        ? _SendButton(key: const ValueKey('send'), onTap: onSend)
                        : IconButton(
                            key: const ValueKey('mic'),
                            tooltip: 'Voice message',
                            onPressed: onVoiceStart,
                            icon: Icon(Icons.mic_none_rounded, color: scheme.onSurfaceVariant),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContextBanner extends StatelessWidget {
  const _ContextBanner({
    required this.editing,
    required this.preview,
    this.onCancel,
  });

  final bool editing;
  final String preview;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      color: scheme.surface,
      padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
      child: Row(
        children: [
          Icon(
            editing ? Icons.edit_rounded : Icons.reply_rounded,
            size: 18,
            color: scheme.primary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  editing ? 'Editing message' : 'Replying',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: scheme.primary,
                  ),
                ),
                Text(
                  preview.isEmpty ? 'Message' : preview,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onCancel,
            icon: Icon(Icons.close_rounded, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _SendButton extends StatelessWidget {
  const _SendButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: const BoxDecoration(
          gradient: PulseTheme.brandGradient,
          shape: BoxShape.circle,
        ),
        child: IconButton(
          onPressed: () {
            HapticFeedback.lightImpact();
            onTap();
          },
          icon: const Icon(Icons.send_rounded, color: Colors.white),
        ),
      ),
    );
  }
}

Future<void> showChatAttachSheet(BuildContext context, {required ValueChanged<String> onPick}) {
  final items = <(IconData, String, String)>[
    (Icons.photo_library_outlined, 'Gallery', 'gallery'),
    (Icons.photo_camera_outlined, 'Camera', 'camera'),
    (Icons.insert_drive_file_outlined, 'Document', 'document'),
    (Icons.gif_box_outlined, 'GIF', 'gif'),
    (Icons.sticky_note_2_outlined, 'Sticker', 'sticker'),
    (Icons.location_on_outlined, 'Location', 'location'),
    (Icons.person_outline_rounded, 'Contact', 'contact'),
    (Icons.poll_outlined, 'Poll', 'poll'),
  ];

  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: GridView.builder(
            shrinkWrap: true,
            itemCount: items.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.9,
            ),
            itemBuilder: (context, i) {
              final (icon, label, key) = items[i];
              return InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  Navigator.pop(ctx);
                  onPick(key);
                },
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
                      child: Icon(icon, color: Theme.of(context).colorScheme.primary),
                    ),
                    const SizedBox(height: 8),
                    Text(label, style: const TextStyle(fontSize: 12)),
                  ],
                ),
              );
            },
          ),
        ),
      );
    },
  );
}
