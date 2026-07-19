import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../features/chat/domain/chat_list_item.dart';
import '../features/chat/domain/presence_typing.dart';
import '../features/chat/media/media_picker_service.dart';
import '../features/chat/presentation/screens/shared_media_screen.dart';
import '../features/chat/presentation/widgets/attachment_panel.dart';
import '../features/chat/presentation/widgets/chat_app_bar.dart';
import '../features/chat/presentation/widgets/chat_chrome.dart';
import '../features/chat/presentation/widgets/chat_composer.dart';
import '../features/chat/presentation/widgets/media_compose_preview.dart';
import '../features/chat/presentation/widgets/media_extras.dart';
import '../features/chat/presentation/widgets/message_actions_sheet.dart';
import '../features/chat/presentation/widgets/premium_chat_bubble.dart';
import '../features/chat/presentation/widgets/realtime_banners.dart';
import '../features/chat/presentation/widgets/sticky_date_header.dart';
import '../features/chat/presentation/widgets/voice_widgets.dart';
import '../features/groups/groups.dart';
import '../features/security/application/privacy_controller.dart';
import '../features/security/device/secure_clipboard.dart';
import '../models/models.dart';
import '../notifications/notification_service.dart';
import '../providers/auth_provider.dart';
import '../providers/call_provider.dart';
import '../providers/chat_provider.dart';
import '../theme/pulse_theme.dart';
import '../theme/theme_controller.dart';

/// Premium production chat thread — virtualized list, pagination, reply,
/// selection, search, drafts, media upload, and voice notes.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.conversationId});

  final String conversationId;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller = TextEditingController();
  final _searchController = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();
  final _mediaPicker = MediaPickerService();
  Timer? _typingDebounce;
  bool _typing = false;
  bool _hasText = false;
  bool _searchOpen = false;
  bool _showJump = false;
  bool _nearBottom = true;
  bool _recording = false;
  bool _hidePinBanner = false;
  String? _mentionQuery;
  List<MentionSuggestion> _mentionSuggestions = [];
  final _spam = SpamGuard();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final chat = context.read<ChatProvider>();
      await chat.openConversation(widget.conversationId);
      final draft = await chat.loadDraft();
      if (!mounted) return;
      if (draft != null && draft.isNotEmpty) {
        _controller.text = draft;
        setState(() => _hasText = true);
      }
    });
  }

  @override
  void dispose() {
    _typingDebounce?.cancel();
    _scroll.removeListener(_onScroll);
    _controller.dispose();
    _searchController.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final pos = _scroll.position;
    // Reverse list: minScrollExtent ~= latest messages
    final nearLatest = pos.pixels <= pos.minScrollExtent + 80;
    final nearOldest = pos.pixels >= pos.maxScrollExtent - 120;
    if (nearOldest) {
      context.read<ChatProvider>().loadOlderMessages();
    }
    if (nearLatest != _nearBottom || (!nearLatest) != _showJump) {
      setState(() {
        _nearBottom = nearLatest;
        _showJump = !nearLatest;
      });
    }
  }

  void _onChanged(String v) {
    final chat = context.read<ChatProvider>();
    final next = v.trim().isNotEmpty;
    setState(() => _hasText = next);
    chat.scheduleDraftSave(v);
    _updateMentions(v);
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

  void _updateMentions(String text) {
    final conv = _conversation(context.read<ChatProvider>());
    final kind = ConversationKind.fromApi(conv?.conversation.type);
    if (!kind.isMultiParty) {
      if (_mentionQuery != null) {
      setState(() {
        _mentionQuery = null;
        _mentionSuggestions = [];
      });
    }
      return;
    }
    final cursor = _controller.selection.baseOffset;
    if (cursor < 0 || cursor > text.length) return;
    final before = text.substring(0, cursor);
    final match = RegExp(r'@([A-Za-z0-9_\.]*)$').firstMatch(before);
    if (match == null) {
      if (_mentionQuery != null) {
        setState(() {
          _mentionQuery = null;
          _mentionSuggestions = [];
        });
      }
      return;
    }
    final q = match.group(1) ?? '';
    final me = context.read<AuthProvider>().user!;
    final snap = GroupSnapshot(conv!);
    final roles = <String, MemberRole>{
      for (final m in snap.membersResolved(me: me)) m.user.id: m.role,
    };
    final suggestions = MentionSuggestionsBar.buildSuggestions(
      query: q,
      members: snap.membersResolved(me: me).map((m) => m.user).toList(),
      roles: roles,
      canMentionEveryone: snap.permissions.canMentionEveryone,
    );
    setState(() {
      _mentionQuery = q;
      _mentionSuggestions = suggestions;
    });
  }

  void _applyMention(MentionSuggestion s) {
    final text = _controller.text;
    final cursor = _controller.selection.baseOffset.clamp(0, text.length);
    final before = text.substring(0, cursor);
    final after = text.substring(cursor);
    final replaced = before.replaceFirst(RegExp(r'@([A-Za-z0-9_\.]*)$'), '${s.insertText} ');
    _controller.value = TextEditingValue(
      text: '$replaced$after',
      selection: TextSelection.collapsed(offset: replaced.length),
    );
    setState(() {
      _mentionQuery = null;
      _mentionSuggestions = [];
      _hasText = _controller.text.trim().isNotEmpty;
    });
  }

  Future<void> _send() async {
    final chat = context.read<ChatProvider>();
    final text = _controller.text;
    if (text.trim().isEmpty && chat.editing == null && !chat.hasComposeAttachments) return;
    if (text.trim().isNotEmpty && !_spam.allowSend(text.trim())) {
      _toast('Slow down a moment');
      return;
    }
    final me = context.read<AuthProvider>().user!;
    _controller.clear();
    setState(() {
      _hasText = false;
      _mentionQuery = null;
      _mentionSuggestions = [];
    });
    _typing = false;
    chat.notifyTyping(false);
    await chat.sendText(text, meId: me.id);
    _jumpToLatest(animated: true);
  }

  void _jumpToLatest({bool animated = true}) {
    if (!_scroll.hasClients) return;
    if (animated) {
      _scroll.animateTo(
        _scroll.position.minScrollExtent,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else {
      _scroll.jumpTo(_scroll.position.minScrollExtent);
    }
  }

  ConversationView? _conversation(ChatProvider chat) {
    for (final c in chat.conversations) {
      if (c.conversation.id == widget.conversationId) return c;
    }
    return null;
  }

  User? _peer(ConversationView? conv, String meId) {
    if (conv == null) return null;
    for (final p in conv.peers) {
      if (p.id != meId) return p;
    }
    return conv.peers.isNotEmpty ? conv.peers.first : null;
  }

  String _subtitle(ChatProvider chat, ConversationView? conv, User? peer, Map<String, String> names) {
    final activity = chat.activitySubtitle(
      conversationId: widget.conversationId,
      names: names,
      meId: context.read<AuthProvider>().user?.id,
    );
    if (activity.isNotEmpty) return activity;
    if (peer == null) {
      final n = conv?.members.length ?? 0;
      return n > 0 ? '$n members' : 'Group';
    }
    final presence = chat.presenceMap[peer.id] ?? peer.presence;
    final hideLastSeen = context.watch<PrivacyController>().hideLastSeen;
    return PresenceCopy.label(
      presence: presence,
      lastSeenAt: peer.lastSeenAt,
      hideLastSeen: hideLastSeen,
    );
  }

  void _maybeJump(ChatProvider chat) {
    final id = chat.jumpToMessageId;
    if (id == null || !_scroll.hasClients) return;
    final idx = chat.indexOfMessageId(id);
    if (idx == null) {
      chat.consumeJumpRequest();
      return;
    }
    final rev = (chat.messages.length - 1 - idx).clamp(0, 1 << 20);
    final target = (rev * 88.0).clamp(
      _scroll.position.minScrollExtent,
      _scroll.position.maxScrollExtent,
    );
    _scroll.animateTo(target, duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);
    chat.consumeJumpRequest();
  }

  Future<void> _startCall({required bool video}) async {
    final me = context.read<AuthProvider>().user!;
    final chat = context.read<ChatProvider>();
    final conv = _conversation(chat);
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
        final detail = await chat.api.getConversation(widget.conversationId);
        if (!mounted) return;
        for (final m in detail.members) {
          if (m.userId != me.id) peers.add(m.userId);
        }
        for (final p in detail.peers) {
          if (!peers.contains(p.id)) peers.add(p.id);
        }
      } catch (_) {}
    }
    if (!mounted) return;
    if (peers.isEmpty) {
      _toast('No participants to call');
      return;
    }
    final peer = _peer(conv, me.id);
    await context.read<CallProvider>().startCall(
          callType: video ? 'video' : 'audio',
          participantIds: peers,
          conversationId: widget.conversationId,
          isGroup: peers.length > 1,
          displayName: peer?.displayName ?? peer?.username,
        );
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _handleMenu(String key) async {
    final chat = context.read<ChatProvider>();
    final me = context.read<AuthProvider>().user!;
    final conv = _conversation(chat);
    final peer = _peer(conv, me.id);
    switch (key) {
      case 'mute':
        final muted = conv?.membership.isMuted ?? false;
        await chat.muteActive(!muted);
        _toast(muted ? 'Unmuted' : 'Muted');
        break;
      case 'clear':
        final ok = await _confirm('Clear chat history?');
        if (ok) await chat.clearActive();
        break;
      case 'block':
        if (peer == null) {
          _toast('No peer to block');
          return;
        }
        final ok = await _confirm('Block ${peer.displayName}?');
        if (ok) {
          await chat.blockPeer(peer.id);
          _toast('User blocked');
        }
        break;
      case 'theme':
        context.read<ThemeController>().toggleLightDark();
        break;
      case 'media':
        if (!mounted) return;
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => SharedMediaScreen(
              messages: context.read<ChatProvider>().messages,
              title: 'Shared media',
            ),
          ),
        );
        break;
      case 'notifications':
        final chat = context.read<ChatProvider>();
        final notif = context.read<NotificationService>();
        final muted = chat.conversations.any(
              (c) => c.conversation.id == widget.conversationId && c.membership.isMuted,
            );
        final next = !muted;
        await chat.api.mute(widget.conversationId, next);
        await notif.settings.muteConversation(widget.conversationId, next);
        if (!mounted) return;
        await chat.loadConversations();
        _toast(next ? 'Conversation muted' : 'Conversation unmuted');
        break;
      case 'profile':
        final kind = ConversationKind.fromApi(conv?.conversation.type);
        if (kind.isMultiParty) {
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => GroupInfoScreen(conversationId: widget.conversationId),
            ),
          );
          await chat.loadConversations();
        } else {
          _toast('Profile — coming soon');
        }
        break;
      case 'members':
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => GroupInfoScreen(conversationId: widget.conversationId),
          ),
        );
        break;
      case 'archive':
        final archived = conv?.membership.isArchived ?? false;
        await chat.archiveActive(!archived);
        _toast(archived ? 'Unarchived' : 'Archived');
        break;
      case 'report':
      case 'export':
      case 'wallpaper':
      case 'disappearing':
        _toast('$key — coming soon');
        break;
    }
  }

  Future<bool> _confirm(String message) async {
    final r = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm'),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('OK')),
        ],
      ),
    );
    return r ?? false;
  }

  Future<void> _onAttachmentAction(AttachmentPanelAction action) async {
    final me = context.read<AuthProvider>().user!;
    final chat = context.read<ChatProvider>();
    try {
      switch (action) {
        case AttachmentPanelAction.gallery:
          chat.notifyUploadActivity(ChatActivityKind.uploadingImage);
          final items = await _mediaPicker.pickGalleryImages();
          final err = chat.addComposeAttachments(items);
          if (err != null) _toast(err);
        case AttachmentPanelAction.camera:
          chat.notifyUploadActivity(ChatActivityKind.uploadingImage);
          final photo = await _mediaPicker.takePhoto();
          if (photo != null) {
            final err = chat.addComposeAttachments([photo]);
            if (err != null) _toast(err);
          }
        case AttachmentPanelAction.video:
          chat.notifyUploadActivity(ChatActivityKind.uploadingFile);
          final source = await showModalBottomSheet<String>(
            context: context,
            builder: (ctx) => SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    leading: const Icon(Icons.videocam_rounded),
                    title: const Text('Record video'),
                    onTap: () => Navigator.pop(ctx, 'camera'),
                  ),
                  ListTile(
                    leading: const Icon(Icons.video_library_rounded),
                    title: const Text('Choose from gallery'),
                    onTap: () => Navigator.pop(ctx, 'gallery'),
                  ),
                ],
              ),
            ),
          );
          if (source == 'camera') {
            final clip = await _mediaPicker.takeVideo();
            if (clip != null) {
              final err = chat.addComposeAttachments([clip]);
              if (err != null) _toast(err);
            }
          } else if (source == 'gallery') {
            final videos = await _mediaPicker.pickGalleryVideos();
            final err = chat.addComposeAttachments(videos);
            if (err != null) _toast(err);
          }
        case AttachmentPanelAction.document:
          chat.notifyUploadActivity(ChatActivityKind.uploadingFile);
          final docs = await _mediaPicker.pickDocuments();
          final err = chat.addComposeAttachments(docs);
          if (err != null) _toast(err);
        case AttachmentPanelAction.audio:
          chat.notifyUploadActivity(ChatActivityKind.uploadingFile);
          final audio = await _mediaPicker.pickAudio();
          final err = chat.addComposeAttachments(audio);
          if (err != null) _toast(err);
        case AttachmentPanelAction.gif:
          chat.notifyUploadActivity(ChatActivityKind.uploadingImage);
          final gifs = await _mediaPicker.pickGifs();
          final err = chat.addComposeAttachments(gifs);
          if (err != null) _toast(err);
        case AttachmentPanelAction.sticker:
          chat.notifyUploadActivity(ChatActivityKind.choosingSticker);
          final stickers = await _mediaPicker.pickGalleryImages(quality: 100);
          final err = chat.addComposeAttachments(stickers);
          if (err != null) _toast(err);
        case AttachmentPanelAction.location:
        case AttachmentPanelAction.liveLocation:
          final live = action == AttachmentPanelAction.liveLocation;
          final payload = await pickAndBuildLocation(context, live: live);
          if (payload == null) return;
          await chat.sendStructured(meId: me.id, type: 'location', body: encodeStructured(payload));
          _jumpToLatest();
        case AttachmentPanelAction.contact:
          final payload = await pickContactPayload(context);
          if (payload == null) return;
          await chat.sendStructured(meId: me.id, type: 'contact', body: encodeStructured(payload));
          _jumpToLatest();
        case AttachmentPanelAction.poll:
          final payload = await showCreatePollDialog(context);
          if (payload == null) return;
          await chat.sendStructured(meId: me.id, type: 'poll', body: encodeStructured(payload));
          _jumpToLatest();
        case AttachmentPanelAction.qr:
          final text = await showQrPayloadDialog(context);
          if (text == null) return;
          await chat.sendText(text, meId: me.id);
          _jumpToLatest();
      }
    } catch (e) {
      _toast(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      chat.clearUploadActivity();
    }
  }

  Future<void> _forwardMessage(MessageView view) async {
    final chat = context.read<ChatProvider>();
    final me = context.read<AuthProvider>().user!;
    final targets = chat.conversations
        .where((c) => c.conversation.id != widget.conversationId)
        .toList();
    if (targets.isEmpty) {
      _toast('No other chats to forward to');
      return;
    }
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: targets.length,
          itemBuilder: (context, i) {
            final c = targets[i];
            return ListTile(
              title: Text(c.displayTitle(me.id)),
              onTap: () => Navigator.pop(ctx, c.conversation.id),
            );
          },
        ),
      ),
    );
    if (picked == null) return;
    chat.enterSelection(view.message.id);
    await chat.forwardSelected(picked);
    _toast('Forwarded');
  }

  Future<void> _onMessageAction(String action, MessageView view) async {
    final chat = context.read<ChatProvider>();
    final me = context.read<AuthProvider>().user!;
    switch (action) {
      case 'reply':
        chat.setReplyTo(view);
        _focus.requestFocus();
        break;
      case 'copy':
        await SecureClipboard.copy(view.message.body);
        _toast('Copied');
        break;
      case 'react':
        final emoji = await showQuickReactionPicker(context);
        if (emoji != null) await chat.react(view.message.id, emoji);
        break;
      case 'edit':
        chat.setEditing(view);
        _controller.text = view.message.body;
        setState(() => _hasText = true);
        _focus.requestFocus();
        break;
      case 'select':
        chat.enterSelection(view.message.id);
        break;
      case 'delete_me':
        chat.enterSelection(view.message.id);
        await chat.deleteSelected(forEveryone: false);
        break;
      case 'delete_everyone':
        chat.enterSelection(view.message.id);
        await chat.deleteSelected(forEveryone: true);
        break;
      case 'pin':
        await chat.togglePin(view.message.id);
        break;
      case 'star':
      case 'bookmark':
        await chat.toggleStar(view.message.id);
        _toast('Starred');
        break;
      case 'forward':
        await _forwardMessage(view);
        break;
      case 'translate':
      case 'info':
      case 'report':
        _toast('$action — coming soon');
        break;
    }
    if (action == 'retry') {
      await chat.retryFailed(view.message.id, meId: me.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final chat = context.watch<ChatProvider>();
    final me = auth.user!;
    final conv = _conversation(chat);
    final peer = _peer(conv, me.id);
    final title = conv?.displayTitle(me.id) ?? 'Chat';
    final avatar = conv?.displayAvatar(me.id);
    final chatColors = ChatColors.of(context);

    final senderNames = <String, String>{
      for (final p in conv?.peers ?? const <User>[])
        p.id: p.displayName.isNotEmpty ? p.displayName : p.username,
    };

    final activityLine = chat.activitySubtitle(
      conversationId: widget.conversationId,
      names: senderNames,
      meId: me.id,
    );
    final typing = activityLine.isNotEmpty;
    final online = peer != null &&
        PresenceCopy.isOnlineDot(chat.presenceMap[peer.id] ?? peer.presence);
    final isGroup = ConversationKind.fromApi(conv?.conversation.type).isMultiParty;
    final snap = conv == null ? null : GroupSnapshot(conv);
    final canCompose = snap?.permissions.canSendMessages ?? true;
    final senderRoles = <String, String>{
      if (snap != null)
        for (final m in snap.membersResolved(me: me)) m.user.id: m.role.label,
    };

    final source = chat.visibleMessages;
    final items = ChatListBuilder.build(
      messages: source,
      meId: me.id,
      isGroup: isGroup,
      senderNames: senderNames,
      senderRoles: senderRoles,
      firstUnreadIndex: chat.isSearchingThread ? null : chat.firstUnreadIndex,
      myUsername: me.username,
    );

    // Reverse list: newest at visual bottom → index 0 in reverse builder
    final reversed = items.reversed.toList(growable: false);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _maybeJump(chat);
    });

    return Scaffold(
      appBar: chat.selectionMode
          ? ChatSelectionBar(
              count: chat.selectedIds.length,
              onClose: chat.clearSelection,
              onCopy: () async {
                final texts = chat.messages
                    .where((m) => chat.selectedIds.contains(m.message.id))
                    .map((m) => m.message.body)
                    .join('\n');
                await SecureClipboard.copy(texts);
                chat.clearSelection();
                _toast('Copied');
              },
              onDelete: () async {
                final ok = await _confirm('Delete selected messages?');
                if (ok) await chat.deleteSelected();
              },
              onForward: () async {
                MessageView? first;
                for (final m in chat.messages) {
                  if (chat.selectedIds.contains(m.message.id)) {
                    first = m;
                    break;
                  }
                }
                if (first != null) await _forwardMessage(first);
              },
            )
          : ChatThreadAppBar(
              title: title,
              avatarUrl: avatar,
              subtitle: _subtitle(chat, conv, peer, senderNames),
              typing: typing,
              online: online,
              verified: false,
              isGroup: isGroup,
              searchOpen: _searchOpen,
              searchController: _searchController,
              onBack: () {
                chat.closeConversation();
                Navigator.of(context).pop();
              },
              onVoiceCall: canCompose || (snap?.permissions.canStartCalls ?? true)
                  ? () => _startCall(video: false)
                  : () => _toast('Calling is unavailable here'),
              onVideoCall: canCompose || (snap?.permissions.canStartCalls ?? true)
                  ? () => _startCall(video: true)
                  : () => _toast('Calling is unavailable here'),
              onToggleSearch: () {
                setState(() {
                  _searchOpen = !_searchOpen;
                  if (!_searchOpen) {
                    _searchController.clear();
                    chat.setThreadSearch('');
                  }
                });
              },
              onSearchChanged: chat.setThreadSearch,
              onMenu: _handleMenu,
            ),
      body: DecoratedBox(
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Theme.of(context).scaffoldBackgroundColor,
              chatColors.wallpaperTint.withValues(alpha: 0.35),
              Theme.of(context).scaffoldBackgroundColor,
            ],
          ),
        ),
        child: Column(
          children: [
            if (!_hidePinBanner)
              PinnedMessagesBanner(
                pinned: chat.pinnedMessages,
                onTap: (m) => chat.jumpToMessage(m.message.id),
                onClose: () => setState(() => _hidePinBanner = true),
              ),
            if (chat.isSearchingThread)
              SearchMatchBar(
                current: chat.searchMatchIndex.clamp(0, 9999),
                total: chat.searchMatchIndexes.length,
                onPrev: chat.prevSearchMatch,
                onNext: chat.nextSearchMatch,
              ),
            Expanded(
              child: Stack(
                children: [
                  if (chat.loadingMessages)
                    const Center(child: CircularProgressIndicator())
                  else if (reversed.isEmpty)
                    Center(
                      child: Text(
                        chat.isSearchingThread ? 'No matches' : 'Say hello 👋',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 16,
                        ),
                      ),
                    )
                  else
                    NotificationListener<ScrollNotification>(
                      onNotification: (_) => false,
                      child: ListView.builder(
                        controller: _scroll,
                        reverse: true,
                        physics: const BouncingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics(),
                        ),
                        padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
                        cacheExtent: 1200,
                        itemCount: reversed.length + (chat.loadingOlder ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (chat.loadingOlder && index == reversed.length) {
                            return const Padding(
                              padding: EdgeInsets.all(12),
                              child: Center(
                                child: SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                              ),
                            );
                          }
                          final item = reversed[index];
                          return switch (item) {
                            ChatDateItem() => DateVisibilityTracker(
                                item: item,
                                onVisible: chat.setStickyDate,
                                child: DateSeparatorChip(item.label),
                              ),
                            ChatUnreadItem(:final count) => UnreadSeparatorChip(count),
                            ChatMessageItem(
                              :final view,
                              :final mine,
                              :final grouped,
                              :final showAvatar,
                              :final senderName,
                              :final senderRole,
                              :final isSystemEvent,
                              :final mentionHighlight,
                            ) =>
                              isSystemEvent
                                  ? GroupEventChip(
                                      event: GroupEvent.tryParse(
                                            type: view.message.type,
                                            body: view.message.body,
                                          ) ??
                                          GroupEvent(
                                            kind: GroupEventKind.unknown,
                                            label: view.message.body.isEmpty
                                                ? 'Group update'
                                                : view.message.body,
                                          ),
                                    )
                                  : TweenAnimationBuilder<double>(
                                key: ValueKey('anim-${view.message.id}'),
                                tween: Tween(begin: 0.92, end: 1),
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeOutCubic,
                                builder: (context, scale, child) => Opacity(
                                  opacity: scale.clamp(0.0, 1.0),
                                  child: Transform.scale(scale: scale, alignment: mine ? Alignment.centerRight : Alignment.centerLeft, child: child),
                                ),
                                child: PremiumChatBubble(
                                  key: ValueKey(view.message.id),
                                  view: view,
                                  mine: mine,
                                  grouped: grouped,
                                  showAvatar: showAvatar,
                                  senderName: senderName,
                                  senderRoleLabel: senderRole,
                                  mentionHighlight: mentionHighlight,
                                  selected: chat.selectedIds.contains(view.message.id),
                                  selectionMode: chat.selectionMode,
                                  replyPreview: chat.messageById(view.message.replyToId),
                                  highlightQuery: chat.threadSearchQuery,
                                  highlighted: chat.highlightMessageId == view.message.id,
                                  onTap: () {
                                    if (chat.selectionMode) {
                                      chat.toggleSelected(view.message.id);
                                    }
                                  },
                                  onDoubleTap: () => chat.react(view.message.id, '❤️'),
                                  onLongPress: () {
                                    if (chat.selectionMode) {
                                      chat.toggleSelected(view.message.id);
                                      return;
                                    }
                                    showMessageActionsSheet(
                                      context,
                                      view: view,
                                      mine: mine,
                                      onAction: (a) => _onMessageAction(a, view),
                                    );
                                  },
                                  onSwipeReply: () {
                                    chat.setReplyTo(view);
                                    _focus.requestFocus();
                                  },
                                  onReplyTap: () {
                                    final rid = view.message.replyToId;
                                    if (rid != null) chat.jumpToMessage(rid);
                                  },
                                  onRetry: () => chat.retryFailed(view.message.id, meId: me.id),
                                ),
                              ),
                          };
                        },
                      ),
                    ),
                  StickyDateHeader(label: chat.stickyDateLabel),
                  if (chat.uploadingMedia)
                    const Positioned(
                      top: 48,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Card(
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                                SizedBox(width: 10),
                                Text('Uploading…'),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (_showJump)
                    Positioned(
                      right: 12,
                      bottom: 12,
                      child: JumpToLatestButton(
                        unread: 0,
                        onTap: () => _jumpToLatest(),
                      ),
                    ),
                ],
              ),
            ),
            if (_recording)
              VoiceRecorderBar(
                onCancel: () {
                  context.read<ChatProvider>().notifyTyping(false);
                  setState(() => _recording = false);
                },
                onSend: (file, durationMs, waveform) async {
                  setState(() => _recording = false);
                  context.read<ChatProvider>().notifyTyping(false);
                  try {
                    await context.read<ChatProvider>().uploadMediaFile(
                          file: file,
                          meId: me.id,
                          mimeType: 'audio/mp4',
                          type: 'voice',
                          durationMs: durationMs,
                          waveform: waveform,
                        );
                  } catch (e) {
                    _toast(e.toString().replaceFirst('Exception: ', ''));
                  }
                  _jumpToLatest();
                },
              )
            else ...[
              UploadQueueBanner(
                items: chat.uploadQueue,
                onRetry: (id) => chat.retryUpload(id, meId: me.id),
                onCancel: chat.cancelUpload,
              ),
              MediaComposePreview(
                items: chat.composeAttachments,
                onRemove: chat.removeComposeAttachment,
                onCaptionChanged: chat.updateComposeCaption,
                onClear: chat.clearComposeAttachments,
              ),
              if (_mentionSuggestions.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                  child: MentionSuggestionsBar(
                    suggestions: _mentionSuggestions,
                    onSelected: _applyMention,
                  ),
                ),
              if (!canCompose)
                Material(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    child: Row(
                      children: [
                        Icon(Icons.campaign_outlined, size: 18),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Only admins can post in this channel',
                            style: TextStyle(fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ChatComposer(
                controller: _controller,
                focusNode: _focus,
                hasText: _hasText || chat.hasComposeAttachments,
                replyTo: chat.replyTo,
                editing: chat.editing,
                onChanged: _onChanged,
                onSend: _send,
                onCancelContext: chat.clearComposerContext,
                onAttach: () => AttachmentPanel.show(context, onAction: _onAttachmentAction),
                onEmoji: () => showEmojiPickerSheet(
                  context,
                  controller: _controller,
                  onChanged: () => _onChanged(_controller.text),
                ),
                onCamera: () => _onAttachmentAction(AttachmentPanelAction.camera),
                onVoiceStart: () {
                  context.read<ChatProvider>().notifyTyping(true, recording: true);
                  setState(() => _recording = true);
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
