import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/models.dart';
import '../notifications/notification_service.dart';
import '../services/api_client.dart';
import '../services/chat_socket.dart';

class ChatProvider extends ChangeNotifier {
  ChatProvider(this.api, this.socket, {this.notifications, this.meIdGetter}) {
    socket.addHandler(_onEvent);
  }

  final ApiClient api;
  final ChatSocket socket;
  final NotificationService? notifications;
  final String? Function()? meIdGetter;
  final _uuid = const Uuid();

  List<ConversationView> conversations = [];
  List<MessageView> messages = [];
  String? activeId;
  bool loadingConversations = false;
  bool loadingMessages = false;
  String filter = 'all'; // all | unread | archived
  String search = '';
  final Map<String, List<String>> typingMap = {};
  final Map<String, String> presenceMap = {};
  String? error;

  Future<void> loadConversations() async {
    loadingConversations = true;
    error = null;
    notifyListeners();
    try {
      final archived = filter == 'archived';
      var list = await api.listConversations(archived: archived);
      if (filter == 'unread') {
        list = list.where((c) => c.membership.unreadCount > 0).toList();
      }
      conversations = list;
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
    } finally {
      loadingConversations = false;
      notifyListeners();
    }
  }

  List<ConversationView> get filtered {
    final q = search.trim().toLowerCase();
    var items = List<ConversationView>.from(conversations);
    if (q.isNotEmpty) {
      items = items.where((c) {
        final title = c.displayTitle(null).toLowerCase();
        final peerHit = c.peers.any(
          (p) => p.displayName.toLowerCase().contains(q) || p.username.toLowerCase().contains(q),
        );
        final body = (c.lastMessage?.body ?? '').toLowerCase();
        return title.contains(q) || peerHit || body.contains(q);
      }).toList();
    }
    items.sort((a, b) {
      if (a.membership.isPinned != b.membership.isPinned) {
        return a.membership.isPinned ? -1 : 1;
      }
      return (b.conversation.lastMessageAt ?? '').compareTo(a.conversation.lastMessageAt ?? '');
    });
    return items;
  }

  Future<void> setFilter(String f) async {
    filter = f;
    notifyListeners();
    await loadConversations();
  }

  void setSearch(String v) {
    search = v;
    notifyListeners();
  }

  Future<void> openConversation(String id) async {
    if (activeId != null && activeId != id) {
      socket.leave(activeId!);
    }
    activeId = id;
    loadingMessages = true;
    messages = [];
    notifyListeners();
    try {
      final list = await api.listMessages(id);
      messages = list;
      socket.join(id);
      final unread = list
          .where((m) => m.message.status != 'read' && m.message.status != 'seen')
          .map((m) => m.message.id)
          .toList();
      if (unread.isNotEmpty) {
        try {
          await api.markRead(id, unread);
        } catch (_) {}
      }
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
    } finally {
      loadingMessages = false;
      notifyListeners();
    }
  }

  void closeConversation() {
    if (activeId != null) socket.leave(activeId!);
    activeId = null;
    messages = [];
    notifyListeners();
  }

  Future<void> sendText(String body, {required String meId}) async {
    final id = activeId;
    if (id == null || body.trim().isEmpty) return;
    final clientId = _uuid.v4();
    final optimistic = MessageView(
      message: Message(
        id: clientId,
        conversationId: id,
        senderId: meId,
        type: 'text',
        body: body.trim(),
        clientMessageId: clientId,
        status: 'sending',
        createdAt: DateTime.now().toUtc().toIso8601String(),
      ),
    );
    messages = [...messages, optimistic];
    notifyListeners();
    try {
      final sent = await api.sendMessage(id, body: body.trim(), clientMessageId: clientId);
      _upsertMessage(sent);
      await loadConversations();
    } catch (e) {
      messages = messages
          .map((m) => m.message.id == clientId
              ? MessageView(message: m.message.copyWith(status: 'failed'))
              : m)
          .toList();
      notifyListeners();
    }
  }

  Future<ConversationView> startDirect(String userId) async {
    final view = await api.createConversation(type: 'direct', memberIds: [userId]);
    await loadConversations();
    await openConversation(view.conversation.id);
    return view;
  }

  Future<void> createGroup() async {
    final view = await api.createConversation(type: 'group', title: 'New group', memberIds: []);
    await loadConversations();
    await openConversation(view.conversation.id);
  }

  Future<List<User>> searchUsers(String q) => api.searchUsers(q);

  Future<void> archiveActive(bool value) async {
    final id = activeId;
    if (id == null) return;
    await api.archive(id, value);
    await loadConversations();
  }

  Future<void> muteActive(bool value) async {
    final id = activeId;
    if (id == null) return;
    await api.mute(id, value);
  }

  Future<void> clearActive() async {
    final id = activeId;
    if (id == null) return;
    await api.clearHistory(id);
    messages = [];
    notifyListeners();
  }

  void notifyTyping(bool typing) {
    final id = activeId;
    if (id == null) return;
    api.typing(id, typing).then((_) {}, onError: (_) {});
  }

  void _upsertMessage(MessageView next) {
    final id = next.message.id;
    final clientId = next.message.clientMessageId;
    final idx = messages.indexWhere(
      (m) => m.message.id == id || (clientId != null && m.message.clientMessageId == clientId),
    );
    if (idx == -1) {
      messages = [...messages, next];
    } else {
      final copy = List<MessageView>.from(messages);
      copy[idx] = next;
      messages = copy;
    }
    notifyListeners();
  }

  String _titleFor(String conversationId) {
    for (final c in conversations) {
      if (c.conversation.id == conversationId) {
        return c.displayTitle(meIdGetter?.call());
      }
    }
    return 'Pulse';
  }

  Future<void> replyFromNotification(String conversationId, String text) async {
    final me = meIdGetter?.call();
    if (me == null || text.trim().isEmpty) return;
    await api.sendMessage(conversationId, body: text.trim());
    await loadConversations();
  }

  void _onEvent(Map<String, dynamic> event) {
    final type = (event['type'] as String?) ?? '';
    final convId = event['conversationId'] as String?;
    final payload = event['payload'];

    if (type == 'message' || type == 'chat_message' || type == 'message_ack') {
      Map<String, dynamic>? raw;
      if (payload is Map<String, dynamic>) {
        if (payload['message'] is Map<String, dynamic>) {
          raw = payload;
        } else if (payload['id'] != null) {
          raw = {'message': payload};
        }
      }
      if (raw != null) {
        final view = MessageView.fromJson(raw);
        final cid = view.message.conversationId;
        if (activeId != null && cid == activeId) {
          _upsertMessage(view);
        } else {
          final me = meIdGetter?.call();
          if (me != null && view.message.senderId != me && notifications != null) {
            final title = _titleFor(cid);
            notifications!.showMessage(
              conversationId: cid,
              title: title,
              body: view.message.body.isEmpty ? 'New message' : view.message.body,
              id: cid.hashCode & 0x7fffffff,
            );
          }
        }
        loadConversations();
      }
      return;
    }

    if (type == 'typing' || type == 'typing_status') {
      if (payload is Map<String, dynamic> && convId != null) {
        final uid = (payload['userId'] as String?) ?? (event['userId'] as String?);
        final isTyping = payload['isTyping'] as bool? ?? true;
        if (uid == null) return;
        final list = List<String>.from(typingMap[convId] ?? const []);
        if (isTyping) {
          if (!list.contains(uid)) list.add(uid);
        } else {
          list.remove(uid);
        }
        typingMap[convId] = list;
        notifyListeners();
      }
      return;
    }

    if (type == 'presence') {
      if (payload is Map<String, dynamic>) {
        final uid = payload['userId'] as String?;
        final status = payload['status'] as String?;
        if (uid != null && status != null) {
          presenceMap[uid] = status;
          notifyListeners();
        }
      }
      return;
    }

    if (type == 'conversation') {
      loadConversations();
    }
  }

  @override
  void dispose() {
    socket.removeHandler(_onEvent);
    super.dispose();
  }
}
