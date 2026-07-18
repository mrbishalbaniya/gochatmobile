import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/auth_provider.dart';
import '../providers/call_provider.dart';
import '../providers/chat_provider.dart';
import '../theme/pulse_theme.dart';
import '../widgets/common.dart';
import '../widgets/message_bubble.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.conversationId});

  final String conversationId;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  Timer? _typingDebounce;
  bool _typing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ChatProvider>().openConversation(widget.conversationId);
    });
  }

  @override
  void dispose() {
    _typingDebounce?.cancel();
    if (_typing) {
      context.read<ChatProvider>().notifyTyping(false);
    }
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    final chat = context.read<ChatProvider>();
    final next = v.trim().isNotEmpty;
    if (next != _typing) {
      _typing = next;
      chat.notifyTyping(next);
    }
    _typingDebounce?.cancel();
    _typingDebounce = Timer(const Duration(seconds: 2), () {
      if (_typing) {
        _typing = false;
        chat.notifyTyping(false);
      }
    });
  }

  Future<void> _send() async {
    final text = _controller.text;
    if (text.trim().isEmpty) return;
    final me = context.read<AuthProvider>().user!;
    _controller.clear();
    _typing = false;
    context.read<ChatProvider>().notifyTyping(false);
    await context.read<ChatProvider>().sendText(text, meId: me.id);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    if (_scroll.hasClients) {
      _scroll.animateTo(
        _scroll.position.maxScrollExtent + 80,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _startCall(BuildContext context, {required bool video}) async {
    final me = context.read<AuthProvider>().user!;
    final chat = context.read<ChatProvider>();
    ConversationView? conv;
    for (final c in chat.conversations) {
      if (c.conversation.id == widget.conversationId) {
        conv = c;
        break;
      }
    }
    final peers = <String>[];
    if (conv != null) {
      for (final p in conv.peers) {
        peers.add(p.id);
      }
      for (final m in conv.members) {
        if (m.userId != me.id && !peers.contains(m.userId)) peers.add(m.userId);
      }
    }
    if (peers.isEmpty) {
      try {
        final api = context.read<ChatProvider>().api;
        final detail = await api.getConversation(widget.conversationId);
        if (!context.mounted) return;
        for (final m in detail.members) {
          if (m.userId != me.id) peers.add(m.userId);
        }
        for (final p in detail.peers) {
          if (!peers.contains(p.id)) peers.add(p.id);
        }
      } catch (_) {}
    }
    if (!context.mounted) return;
    if (peers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No participants to call')),
      );
      return;
    }
    await context.read<CallProvider>().startCall(
          callType: video ? 'video' : 'audio',
          participantIds: peers,
          conversationId: widget.conversationId,
        );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final chat = context.watch<ChatProvider>();
    final me = auth.user!;
    ConversationView? conv;
    for (final c in chat.conversations) {
      if (c.conversation.id == widget.conversationId) {
        conv = c;
        break;
      }
    }
    final title = conv?.displayTitle(me.id) ?? 'Chat';
    final avatar = conv?.displayAvatar(me.id);
    final typing = (chat.typingMap[widget.conversationId] ?? const []).isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            chat.closeConversation();
            Navigator.of(context).pop();
          },
        ),
        titleSpacing: 0,
        title: Row(
          children: [
            PulseAvatar(name: title, url: avatar, size: 36),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16)),
                  Text(
                    typing ? 'Typing…' : 'Matched chat',
                    style: TextStyle(
                      fontSize: 12,
                      color: typing ? PulseColors.primary : PulseColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Voice call',
            icon: const Icon(Icons.call),
            onPressed: () => _startCall(context, video: false),
          ),
          IconButton(
            tooltip: 'Video call',
            icon: const Icon(Icons.videocam),
            onPressed: () => _startCall(context, video: true),
          ),
          PopupMenuButton<String>(
            onSelected: (v) async {
              final c = context.read<ChatProvider>();
              if (v == 'mute') await c.muteActive(true);
              if (v == 'archive') {
                await c.archiveActive(true);
                if (context.mounted) Navigator.pop(context);
              }
              if (v == 'clear') await c.clearActive();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'mute', child: Text('Mute')),
              PopupMenuItem(value: 'archive', child: Text('Archive')),
              PopupMenuItem(value: 'clear', child: Text('Clear history')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: chat.loadingMessages
                ? const Center(child: CircularProgressIndicator(color: PulseColors.primary))
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                    itemCount: chat.messages.length,
                    itemBuilder: (context, i) {
                      final view = chat.messages[i];
                      final mine = view.message.senderId == me.id;
                      final prev = i > 0 ? chat.messages[i - 1] : null;
                      final grouped = prev != null &&
                          prev.message.senderId == view.message.senderId &&
                          _sameDay(prev.message.createdAt, view.message.createdAt);
                      final showDate = prev == null ||
                          !_sameDay(prev.message.createdAt, view.message.createdAt);
                      return Column(
                        children: [
                          if (showDate) DateChip(_dateLabel(view.message.createdAt)),
                          MessageBubble(view: view, mine: mine, grouped: grouped),
                        ],
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: PulseColors.border)),
                color: PulseColors.background,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      onChanged: _onChanged,
                      minLines: 1,
                      maxLines: 4,
                      decoration: InputDecoration(
                        hintText: 'Message…',
                        filled: true,
                        fillColor: PulseColors.surface,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(999),
                          borderSide: const BorderSide(color: PulseColors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(999),
                          borderSide: const BorderSide(color: PulseColors.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(999),
                          borderSide: const BorderSide(color: PulseColors.primary),
                        ),
                      ),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: Colors.transparent,
                    child: Ink(
                      decoration: const BoxDecoration(
                        gradient: PulseTheme.brandGradient,
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        onPressed: _send,
                        icon: const Icon(Icons.send_rounded, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool _sameDay(String a, String b) {
    try {
      final da = DateTime.parse(a).toLocal();
      final db = DateTime.parse(b).toLocal();
      return da.year == db.year && da.month == db.month && da.day == db.day;
    } catch (_) {
      return false;
    }
  }

  String _dateLabel(String iso) {
    try {
      final d = DateTime.parse(iso).toLocal();
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final day = DateTime(d.year, d.month, d.day);
      if (day == today) return 'Today';
      if (day == today.subtract(const Duration(days: 1))) return 'Yesterday';
      return '${d.day}/${d.month}/${d.year}';
    } catch (_) {
      return '';
    }
  }
}
