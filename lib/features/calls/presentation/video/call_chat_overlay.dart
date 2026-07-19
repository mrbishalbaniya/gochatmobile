import 'dart:ui';

import 'package:flutter/material.dart';

import 'video_call_theme.dart';

/// In-call mini chat that stays on top of video.
class CallChatOverlay extends StatefulWidget {
  const CallChatOverlay({
    super.key,
    required this.onClose,
    required this.onSend,
    this.messages = const [],
  });

  final VoidCallback onClose;
  final ValueChanged<String> onSend;
  final List<(String author, String text)> messages;

  @override
  State<CallChatOverlay> createState() => _CallChatOverlayState();
}

class _CallChatOverlayState extends State<CallChatOverlay> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send() {
    final t = _controller.text.trim();
    if (t.isEmpty) return;
    widget.onSend(t);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: EdgeInsets.fromLTRB(12, 0, 12, 100 + bottom),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              height: 260,
              decoration: BoxDecoration(
                color: VideoCallTheme.glass,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: Colors.white12),
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 8, 4, 4),
                    child: Row(
                      children: [
                        const Text('In-call chat', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                        const Spacer(),
                        IconButton(
                          onPressed: widget.onClose,
                          icon: const Icon(Icons.close_rounded, color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: widget.messages.isEmpty
                        ? const Center(child: Text('Say hi 👋', style: TextStyle(color: Colors.white38)))
                        : ListView.builder(
                            controller: _scroll,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            itemCount: widget.messages.length,
                            itemBuilder: (context, i) {
                              final m = widget.messages[i];
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: RichText(
                                  text: TextSpan(
                                    children: [
                                      TextSpan(
                                        text: '${m.$1}: ',
                                        style: const TextStyle(color: VideoCallTheme.controlActive, fontWeight: FontWeight.w700),
                                      ),
                                      TextSpan(text: m.$2, style: const TextStyle(color: Colors.white)),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _controller,
                            style: const TextStyle(color: Colors.white),
                            onSubmitted: (_) => _send(),
                            decoration: InputDecoration(
                              hintText: 'Message…',
                              hintStyle: const TextStyle(color: Colors.white38),
                              filled: true,
                              fillColor: Colors.white10,
                              isDense: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filled(
                          onPressed: _send,
                          style: IconButton.styleFrom(backgroundColor: VideoCallTheme.controlActive),
                          icon: const Icon(Icons.send_rounded, color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
