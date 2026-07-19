import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../features/chat/data/pending_message_queue.dart';
import '../features/chat/domain/media_url.dart';
import '../features/chat/domain/presence_typing.dart';
import '../features/chat/media/attachment_kind.dart';
import '../features/chat/media/media_upload_item.dart';
import '../features/security/application/privacy_controller.dart';
import '../models/models.dart';
import '../notifications/notification_service.dart';
import '../services/api_client.dart';
import '../services/chat_socket.dart';

class ChatProvider extends ChangeNotifier {
  ChatProvider(
    this.api,
    this.socket, {
    this.notifications,
    this.meIdGetter,
    this.privacy,
    OfflineSyncQueue? syncQueue,
  }) {
    socket.addHandler(_onEvent);
    _syncQueue = syncQueue ?? OfflineSyncQueue();
    _pending = PendingMessageQueue(queue: _syncQueue);
    _connectivitySub = Connectivity().onConnectivityChanged.listen((_) {
      flushPending();
    });
    _activitySweep = Timer.periodic(const Duration(seconds: 2), (_) => _pruneActivities());
  }

  final ApiClient api;
  final ChatSocket socket;
  final NotificationService? notifications;
  final String? Function()? meIdGetter;
  final PrivacyController? privacy;
  final _uuid = const Uuid();
  late final OfflineSyncQueue _syncQueue;
  late final PendingMessageQueue _pending;
  StreamSubscription? _connectivitySub;

  List<ConversationView> conversations = [];
  List<MessageView> messages = [];
  String? activeId;
  bool loadingConversations = false;
  bool loadingMessages = false;
  bool loadingOlder = false;
  bool uploadingMedia = false;
  bool hasMoreOlder = true;
  String filter = 'all'; // all | unread | archived
  String search = '';
  final Map<String, List<String>> typingMap = {};
  final Map<String, String> presenceMap = {};
  String? error;
  String stickyDateLabel = '';
  String? highlightMessageId;
  String? jumpToMessageId;
  List<MessageView> pinnedMessages = [];
  int searchMatchIndex = -1;
  List<int> searchMatchIndexes = [];

  /// Composer / thread UI state
  MessageView? replyTo;
  MessageView? editing;
  final Set<String> selectedIds = {};
  bool selectionMode = false;
  String threadSearchQuery = '';
  int? firstUnreadIndex;
  Timer? _draftDebounce;
  Timer? _activitySweep;
  Timer? _highlightClear;

  /// Pending attachments in the composer (preview before send).
  final List<ComposeAttachment> composeAttachments = [];

  /// Active / recent upload jobs for the queue banner.
  final List<MediaUploadItem> uploadQueue = [];
  final Set<String> _cancelledUploads = {};
  int _activeUploadWorkers = 0;
  static const _maxParallelUploads = 3;

  /// conversationId -> userId -> activity
  final Map<String, Map<String, ChatActivity>> activityByConv = {};
  final Set<String> starredIds = {};

  bool get isSearchingThread => threadSearchQuery.trim().isNotEmpty;
  bool get hasComposeAttachments => composeAttachments.isNotEmpty;

  void setStickyDate(String label) {
    if (stickyDateLabel == label) return;
    stickyDateLabel = label;
    notifyListeners();
  }

  List<MessageView> get visibleMessages {
    final q = threadSearchQuery.trim().toLowerCase();
    if (q.isEmpty) return messages;
    return messages.where((m) => m.message.body.toLowerCase().contains(q)).toList();
  }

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

  void setThreadSearch(String q) {
    threadSearchQuery = q;
    _recomputeSearchMatches();
    notifyListeners();
  }

  void _recomputeSearchMatches() {
    searchMatchIndexes = [];
    searchMatchIndex = -1;
    final q = threadSearchQuery.trim().toLowerCase();
    if (q.isEmpty) return;
    for (var i = 0; i < messages.length; i++) {
      if (messages[i].message.body.toLowerCase().contains(q)) {
        searchMatchIndexes.add(i);
      }
    }
    if (searchMatchIndexes.isNotEmpty) {
      searchMatchIndex = 0;
      highlightMessage(messages[searchMatchIndexes.first].message.id);
      jumpToMessageId = messages[searchMatchIndexes.first].message.id;
    }
  }

  void nextSearchMatch() {
    if (searchMatchIndexes.isEmpty) return;
    searchMatchIndex = (searchMatchIndex + 1) % searchMatchIndexes.length;
    final id = messages[searchMatchIndexes[searchMatchIndex]].message.id;
    highlightMessage(id);
    jumpToMessageId = id;
    notifyListeners();
  }

  void prevSearchMatch() {
    if (searchMatchIndexes.isEmpty) return;
    searchMatchIndex = (searchMatchIndex - 1) < 0 ? searchMatchIndexes.length - 1 : searchMatchIndex - 1;
    final id = messages[searchMatchIndexes[searchMatchIndex]].message.id;
    highlightMessage(id);
    jumpToMessageId = id;
    notifyListeners();
  }

  void highlightMessage(String id) {
    highlightMessageId = id;
    _highlightClear?.cancel();
    _highlightClear = Timer(const Duration(seconds: 2), () {
      highlightMessageId = null;
      notifyListeners();
    });
    notifyListeners();
  }

  void consumeJumpRequest() {
    jumpToMessageId = null;
  }

  void jumpToMessage(String id) {
    jumpToMessageId = id;
    highlightMessage(id);
  }

  List<ChatActivity> activitiesFor(String conversationId) {
    final map = activityByConv[conversationId];
    if (map == null) return const [];
    return map.values.where((a) => !a.isExpired).toList();
  }

  String activitySubtitle({
    required String conversationId,
    required Map<String, String> names,
    String? meId,
    String? fallback,
  }) {
    final copy = TypingCopy.format(
      activities: activitiesFor(conversationId),
      names: names,
      meId: meId,
    );
    if (copy.isNotEmpty) return copy;
    return fallback ?? '';
  }

  void _setActivity(String convId, String userId, ChatActivityKind kind, {bool clear = false}) {
    final map = Map<String, ChatActivity>.from(activityByConv[convId] ?? {});
    if (clear) {
      map.remove(userId);
    } else {
      map[userId] = ChatActivity(userId: userId, kind: kind, updatedAt: DateTime.now());
    }
    activityByConv[convId] = map;
    notifyListeners();
  }

  void _pruneActivities() {
    var changed = false;
    for (final entry in activityByConv.entries) {
      final next = Map<String, ChatActivity>.from(entry.value)
        ..removeWhere((_, v) => v.isExpired);
      if (next.length != entry.value.length) {
        activityByConv[entry.key] = next;
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }

  Future<void> loadPinned() async {
    final id = activeId;
    if (id == null) return;
    try {
      final ids = await api.listPinnedIds(id);
      pinnedMessages = ids.map(messageById).whereType<MessageView>().toList();
      // Mark isPinned on loaded messages
      for (final mid in ids) {
        final cur = messageById(mid);
        if (cur != null && !cur.message.isPinned) {
          _upsertMessage(cur.copyWith(message: cur.message.copyWith(isPinned: true)));
        }
      }
      pinnedMessages = ids.map(messageById).whereType<MessageView>().toList();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> togglePin(String messageId) async {
    final id = activeId;
    if (id == null) return;
    final current = messageById(messageId);
    final next = !(current?.message.isPinned ?? false);
    try {
      await api.pinMessage(id, messageId, next);
      if (current != null) {
        _upsertMessage(
          current.copyWith(message: current.message.copyWith(isPinned: next)),
        );
      }
      await loadPinned();
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
    }
  }

  Future<void> toggleStar(String messageId) async {
    final starred = !starredIds.contains(messageId);
    try {
      await api.starMessage(messageId, starred);
      if (starred) {
        starredIds.add(messageId);
      } else {
        starredIds.remove(messageId);
      }
      notifyListeners();
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
    }
  }

  Future<void> forwardSelected(String targetConversationId) async {
    final ids = selectedIds.toList();
    if (ids.isEmpty) return;
    try {
      await api.forwardMessages(targetConversationId: targetConversationId, messageIds: ids);
      clearSelection();
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
    }
  }

  Future<void> openConversation(String id) async {
    if (activeId != null && activeId != id) {
      socket.leave(activeId!);
      _persistDraft();
    }
    activeId = id;
    loadingMessages = true;
    hasMoreOlder = true;
    messages = [];
    replyTo = null;
    editing = null;
    clearSelection();
    threadSearchQuery = '';
    firstUnreadIndex = null;
    notifications?.cancelConversation(id);
    notifyListeners();
    try {
      final list = await api.listMessages(id, limit: 50);
      messages = list;
      hasMoreOlder = list.length >= 50;
      ConversationView? conv;
      for (final c in conversations) {
        if (c.conversation.id == id) {
          conv = c;
          break;
        }
      }
      final unreadCount = conv?.membership.unreadCount ?? 0;
      if (unreadCount > 0 && list.isNotEmpty) {
        final start = (list.length - unreadCount).clamp(0, list.length);
        firstUnreadIndex = start;
      }
      socket.join(id);
      final unread = list
          .where((m) => m.message.status != 'read' && m.message.status != 'seen')
          .map((m) => m.message.id)
          .toList();
      if (unread.isNotEmpty && (privacy?.sendReadReceipts ?? true)) {
        try {
          await api.markRead(id, unread);
        } catch (_) {}
      }
      await flushPending();
      await loadPinned();
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
    } finally {
      loadingMessages = false;
      notifyListeners();
    }
  }

  Future<String?> loadDraft() async {
    final id = activeId;
    if (id == null) return null;
    try {
      return await api.getDraft(id);
    } catch (_) {
      return null;
    }
  }

  void scheduleDraftSave(String body) {
    _draftDebounce?.cancel();
    _draftDebounce = Timer(const Duration(milliseconds: 600), () {
      final id = activeId;
      if (id == null) return;
      api.saveDraft(id, body).then((_) {}, onError: (_) {});
    });
  }

  void _persistDraft() {
    _draftDebounce?.cancel();
  }

  Future<void> loadOlderMessages() async {
    final id = activeId;
    if (id == null || loadingOlder || !hasMoreOlder || messages.isEmpty) return;
    loadingOlder = true;
    notifyListeners();
    try {
      final before = messages.first.message.createdAt;
      final older = await api.listMessages(id, before: before, limit: 40);
      if (older.isEmpty) {
        hasMoreOlder = false;
      } else {
        final existing = messages.map((m) => m.message.id).toSet();
        final unique = older.where((m) => !existing.contains(m.message.id)).toList();
        messages = [...unique, ...messages];
        if (firstUnreadIndex != null) {
          firstUnreadIndex = firstUnreadIndex! + unique.length;
        }
        hasMoreOlder = older.length >= 40;
      }
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
    } finally {
      loadingOlder = false;
      notifyListeners();
    }
  }

  void closeConversation() {
    _persistDraft();
    if (activeId != null) socket.leave(activeId!);
    activeId = null;
    messages = [];
    replyTo = null;
    editing = null;
    clearSelection();
    threadSearchQuery = '';
    firstUnreadIndex = null;
    notifyListeners();
  }

  void setReplyTo(MessageView? view) {
    replyTo = view;
    editing = null;
    notifyListeners();
  }

  void setEditing(MessageView? view) {
    editing = view;
    replyTo = null;
    notifyListeners();
  }

  void clearComposerContext() {
    replyTo = null;
    editing = null;
    notifyListeners();
  }

  void enterSelection(String messageId) {
    selectionMode = true;
    selectedIds
      ..clear()
      ..add(messageId);
    notifyListeners();
  }

  void toggleSelected(String messageId) {
    if (selectedIds.contains(messageId)) {
      selectedIds.remove(messageId);
    } else {
      selectedIds.add(messageId);
    }
    if (selectedIds.isEmpty) selectionMode = false;
    notifyListeners();
  }

  void clearSelection() {
    selectionMode = false;
    selectedIds.clear();
    notifyListeners();
  }

  Future<void> sendText(String body, {required String meId}) async {
    final id = activeId;
    if (id == null) return;

    if (composeAttachments.isNotEmpty) {
      final caption = body.trim();
      final batch = List<ComposeAttachment>.from(composeAttachments);
      clearComposeAttachments();
      for (final item in batch) {
        if (caption.isNotEmpty && item.caption.trim().isEmpty) {
          item.caption = caption;
        }
      }
      await enqueueComposeUploads(batch, meId: meId);
      return;
    }

    if (body.trim().isEmpty && editing == null) return;

    if (editing != null) {
      final editId = editing!.message.id;
      final text = body.trim();
      try {
        final updated = await api.editMessage(editId, text);
        _upsertMessage(updated);
        clearComposerContext();
        await api.saveDraft(id, '');
      } catch (e) {
        await _syncQueue.enqueue(
          type: SyncOpType.edit,
          conversationId: id,
          payload: {'messageId': editId, 'body': text},
        );
        clearComposerContext();
        error = e.toString().replaceFirst('Exception: ', '');
        notifyListeners();
      }
      return;
    }

    final clientId = _uuid.v4();
    final replyId = replyTo?.message.id;
    final optimistic = MessageView(
      message: Message(
        id: clientId,
        conversationId: id,
        senderId: meId,
        type: 'text',
        body: body.trim(),
        replyToId: replyId,
        clientMessageId: clientId,
        status: 'sending',
        createdAt: DateTime.now().toUtc().toIso8601String(),
      ),
    );
    messages = [...messages, optimistic];
    clearComposerContext();
    notifyListeners();
    try {
      final sent = await api.sendMessage(
        id,
        body: body.trim(),
        clientMessageId: clientId,
        replyToId: replyId,
      );
      _upsertMessage(sent);
      await api.saveDraft(id, '');
      await loadConversations();
    } catch (e) {
      messages = messages
          .map((m) => m.message.id == clientId
              ? MessageView(message: m.message.copyWith(status: 'failed'))
              : m)
          .toList();
      await _pending.enqueue(
        PendingOutbound(
          conversationId: id,
          body: body.trim(),
          clientMessageId: clientId,
          replyToId: replyId,
          createdAt: DateTime.now().toUtc().toIso8601String(),
        ),
      );
      notifyListeners();
    }
  }

  // --- Compose attachments -------------------------------------------------

  String? addComposeAttachments(List<ComposeAttachment> items) {
    if (items.isEmpty) return null;
    if (composeAttachments.length + items.length > MediaLimits.maxBatch) {
      return 'Too many files (max ${MediaLimits.maxBatch})';
    }
    for (final item in items) {
      final err = MediaValidation.validateFile(item.file, mime: item.mimeType);
      if (err != null) return '${item.fileName}: $err';
      if (composeAttachments.any((e) => e.file.path == item.file.path)) {
        continue; // skip duplicate paths
      }
      composeAttachments.add(item);
    }
    notifyListeners();
    return null;
  }

  void removeComposeAttachment(String id) {
    composeAttachments.removeWhere((e) => e.id == id);
    notifyListeners();
  }

  void clearComposeAttachments() {
    composeAttachments.clear();
    notifyListeners();
  }

  void updateComposeCaption(String id, String caption) {
    for (final e in composeAttachments) {
      if (e.id == id) {
        e.caption = caption;
        break;
      }
    }
    notifyListeners();
  }

  Future<void> enqueueComposeUploads(List<ComposeAttachment> items, {required String meId}) async {
    for (final c in items) {
      final job = MediaUploadItem.fromFile(
        c.file,
        mimeType: c.mimeType,
        caption: c.caption.trim().isEmpty ? null : c.caption.trim(),
      );
      uploadQueue.insert(0, job);
    }
    uploadingMedia = uploadQueue.any((e) => e.status == MediaUploadStatus.queued || e.status == MediaUploadStatus.uploading);
    notifyListeners();
    _pumpUploadQueue(meId: meId);
  }

  MediaUploadItem? _uploadById(String jobId) {
    for (final j in uploadQueue) {
      if (j.id == jobId) return j;
    }
    return null;
  }

  Future<void> retryUpload(String jobId, {required String meId}) async {
    final job = _uploadById(jobId);
    if (job == null) return;
    job.status = MediaUploadStatus.queued;
    job.progress = 0;
    job.error = null;
    _cancelledUploads.remove(jobId);
    notifyListeners();
    _pumpUploadQueue(meId: meId);
  }

  void cancelUpload(String jobId) {
    _cancelledUploads.add(jobId);
    final job = _uploadById(jobId);
    if (job == null) return;
    job.status = MediaUploadStatus.cancelled;
    job.error = 'Cancelled';
    uploadingMedia = uploadQueue.any((e) => e.status == MediaUploadStatus.queued || e.status == MediaUploadStatus.uploading);
    notifyListeners();
  }

  void _pumpUploadQueue({required String meId}) {
    while (_activeUploadWorkers < _maxParallelUploads) {
      MediaUploadItem? next;
      for (final j in uploadQueue) {
        if (j.status == MediaUploadStatus.queued && !_cancelledUploads.contains(j.id)) {
          next = j;
          break;
        }
      }
      if (next == null) break;
      next.status = MediaUploadStatus.uploading;
      next.progress = 0.05;
      _activeUploadWorkers++;
      notifyListeners();
      final job = next;
      () async {
        try {
          await uploadMediaFile(
            file: job.file,
            meId: meId,
            caption: job.caption,
            mimeType: job.mimeType,
            type: job.kind.messageType,
            durationMs: job.durationMs,
            waveform: job.waveform,
            onProgress: (p) {
              if (_cancelledUploads.contains(job.id)) return;
              job.progress = p.clamp(0.05, 0.95);
              notifyListeners();
            },
          );
          if (_cancelledUploads.contains(job.id)) {
            job.status = MediaUploadStatus.cancelled;
          } else {
            job.status = MediaUploadStatus.completed;
            job.progress = 1;
          }
        } catch (e) {
          if (_cancelledUploads.contains(job.id)) {
            job.status = MediaUploadStatus.cancelled;
          } else {
            job.status = MediaUploadStatus.failed;
            job.error = e.toString().replaceFirst('Exception: ', '');
          }
        } finally {
          _activeUploadWorkers--;
          uploadingMedia = uploadQueue.any((e) => e.status == MediaUploadStatus.queued || e.status == MediaUploadStatus.uploading);
          notifyListeners();
          _pumpUploadQueue(meId: meId);
        }
      }();
    }
  }

  /// Structured non-file messages (location / contact / poll) via existing send API.
  Future<void> sendStructured({
    required String meId,
    required String type,
    required String body,
  }) async {
    final id = activeId;
    if (id == null) return;
    final clientId = _uuid.v4();
    final optimistic = MessageView(
      message: Message(
        id: clientId,
        conversationId: id,
        senderId: meId,
        type: type,
        body: body,
        clientMessageId: clientId,
        status: 'sending',
        createdAt: DateTime.now().toUtc().toIso8601String(),
      ),
    );
    messages = [...messages, optimistic];
    notifyListeners();
    try {
      final sent = await api.sendMessage(id, body: body, type: type, clientMessageId: clientId);
      _upsertMessage(sent);
      await loadConversations();
    } catch (e) {
      messages = messages
          .map((m) => m.message.id == clientId
              ? MessageView(message: m.message.copyWith(status: 'failed'))
              : m)
          .toList();
      error = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
    }
  }

  Future<void> flushPending() async {
    final me = meIdGetter?.call();
    if (me == null) return;
    final items = await _pending.load();
    if (items.isEmpty) return;
    for (final item in List<PendingOutbound>.from(items)) {
      try {
        final sent = await api.sendMessage(
          item.conversationId,
          body: item.body,
          clientMessageId: item.clientMessageId,
          replyToId: item.replyToId,
        );
        await _pending.remove(item.clientMessageId);
        if (activeId == item.conversationId) {
          _upsertMessage(sent);
        }
      } catch (_) {
        break;
      }
    }
  }

  Future<void> uploadMediaFile({
    required File file,
    required String meId,
    String? caption,
    String? mimeType,
    String? type,
    int? durationMs,
    String? waveform,
    void Function(double progress)? onProgress,
  }) async {
    final id = activeId;
    if (id == null) return;
    uploadingMedia = true;
    error = null;
    notifyListeners();
    final clientId = _uuid.v4();
    final msgType = type ?? guessMessageTypeFromMime(mimeType, fileName: p.basename(file.path));
    final optimistic = MessageView(
      message: Message(
        id: clientId,
        conversationId: id,
        senderId: meId,
        type: msgType,
        body: caption ?? '',
        clientMessageId: clientId,
        status: 'sending',
        createdAt: DateTime.now().toUtc().toIso8601String(),
      ),
      attachments: [
        {
          'fileName': p.basename(file.path),
          'mimeType': mimeType ?? '',
          'url': file.path,
          'local': true,
          'durationMs': durationMs,
          'waveform': waveform,
        },
      ],
    );
    messages = [...messages, optimistic];
    notifyListeners();
    onProgress?.call(0.1);
    try {
      final sent = await api.uploadAttachment(
        id,
        file: file,
        fileName: p.basename(file.path),
        mimeType: mimeType,
        body: caption,
        type: msgType == 'audio' ? 'voice' : msgType,
        durationMs: durationMs,
        waveform: waveform,
      );
      onProgress?.call(1);
      _upsertMessage(sent);
      await loadConversations();
    } catch (e) {
      messages = messages
          .map((m) => m.message.id == clientId
              ? MessageView(
                  message: m.message.copyWith(status: 'failed'),
                  attachments: m.attachments,
                )
              : m)
          .toList();
      error = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      rethrow;
    } finally {
      uploadingMedia = uploadQueue.any((e) => e.status == MediaUploadStatus.queued || e.status == MediaUploadStatus.uploading);
      notifyListeners();
    }
  }

  Future<void> retryFailed(String localId, {required String meId}) async {
    MessageView? failed;
    for (final m in messages) {
      if (m.message.id == localId && m.message.status == 'failed') {
        failed = m;
        break;
      }
    }
    if (failed == null) return;
    messages = messages.where((m) => m.message.id != localId).toList();
    notifyListeners();
    if (failed.message.replyToId != null) {
      replyTo = messageById(failed.message.replyToId);
    }
    await sendText(failed.message.body, meId: meId);
  }

  Future<void> react(String messageId, String emoji) async {
    // Optimistic local patch
    messages = messages.map((m) {
      if (m.message.id != messageId) return m;
      final reactions = List<Map<String, dynamic>>.from(m.reactions);
      final idx = reactions.indexWhere((r) => r['emoji'] == emoji);
      if (idx >= 0) {
        final count = (reactions[idx]['count'] as num?)?.toInt() ?? 1;
        reactions[idx] = {...reactions[idx], 'count': count + 1};
      } else {
        reactions.add({'emoji': emoji, 'count': 1});
      }
      return m.copyWith(reactions: reactions);
    }).toList();
    notifyListeners();

    try {
      await api.reactMessage(messageId, emoji);
    } catch (e) {
      final cid = activeId;
      if (cid != null) {
        await _syncQueue.enqueue(
          type: SyncOpType.reaction,
          conversationId: cid,
          payload: {'messageId': messageId, 'emoji': emoji},
        );
      } else {
        error = e.toString().replaceFirst('Exception: ', '');
        notifyListeners();
      }
    }
  }

  Future<void> deleteSelected({bool forEveryone = false}) async {
    final ids = selectedIds.toList();
    final cid = activeId;
    for (final id in ids) {
      try {
        await api.deleteMessage(id, forEveryone: forEveryone);
        messages = messages.where((m) => m.message.id != id).toList();
      } catch (_) {
        if (cid != null) {
          await _syncQueue.enqueue(
            type: SyncOpType.delete,
            conversationId: cid,
            payload: {'messageId': id, 'forEveryone': forEveryone},
          );
          messages = messages.where((m) => m.message.id != id).toList();
        }
      }
    }
    clearSelection();
    notifyListeners();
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

  /// Creates a multi-party space via [GroupsRepository]-compatible params.
  Future<ConversationView> createSpace({
    required String type,
    required String title,
    String? description,
    List<String> memberIds = const [],
  }) async {
    final view = await api.createConversation(
      type: type,
      title: title,
      description: description,
      memberIds: memberIds,
    );
    await loadConversations();
    await openConversation(view.conversation.id);
    return view;
  }

  Future<void> addMembersToActive(List<String> memberIds) async {
    final id = activeId;
    if (id == null || memberIds.isEmpty) return;
    await api.addMembers(id, memberIds);
    await loadConversations();
    if (activeId == id) {
      final detail = await api.getConversation(id);
      final idx = conversations.indexWhere((c) => c.conversation.id == id);
      if (idx >= 0) {
        conversations = [...conversations]..[idx] = detail;
        notifyListeners();
      }
    }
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
    await loadConversations();
  }

  Future<void> clearActive() async {
    final id = activeId;
    if (id == null) return;
    await api.clearHistory(id);
    messages = [];
    notifyListeners();
  }

  Future<void> blockPeer(String userId) async {
    await api.blockUser(userId);
  }

  void notifyTyping(bool typing, {bool recording = false}) {
    final id = activeId;
    if (id == null) return;
    if (!(privacy?.sendTyping ?? true)) return;
    api.typing(id, typing || recording, isRecording: recording).then((_) {}, onError: (_) {});
    socket.send({
      'type': recording ? 'recording' : 'typing',
      'conversationId': id,
      'payload': {'isTyping': typing || recording, 'isRecording': recording},
    });
  }

  void notifyUploadActivity(ChatActivityKind kind) {
    final id = activeId;
    final me = meIdGetter?.call();
    if (id == null || me == null) return;
    if (!(privacy?.sendTyping ?? true)) return;
    _setActivity(id, me, kind);
    // Local-only richer activity; peers still see typing/recording via API.
    api.typing(id, true, isRecording: kind == ChatActivityKind.recording).then((_) {}, onError: (_) {});
  }

  void clearUploadActivity() {
    final id = activeId;
    final me = meIdGetter?.call();
    if (id == null || me == null) return;
    _setActivity(id, me, ChatActivityKind.typing, clear: true);
    api.typing(id, false).then((_) {}, onError: (_) {});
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
      final prev = copy[idx];
      copy[idx] = next.copyWith(
        deletedLocally: next.deletedLocally || prev.deletedLocally,
        reactions: next.reactions.isEmpty ? prev.reactions : next.reactions,
        attachments: next.attachments.isEmpty ? prev.attachments : next.attachments,
      );
      messages = copy;
    }
    notifyListeners();
  }

  void _applyReceipt(List<String> messageIds, String status) {
    var changed = false;
    messages = messages.map((m) {
      if (!messageIds.contains(m.message.id)) return m;
      // Don't downgrade read -> delivered
      final cur = m.message.status;
      if (cur == 'read' || cur == 'seen') return m;
      if (status == 'delivered' && (cur == 'delivered' || cur == 'read' || cur == 'seen')) return m;
      changed = true;
      return m.copyWith(message: m.message.copyWith(status: status));
    }).toList();
    if (changed) notifyListeners();
  }

  void _applyReaction({
    required String messageId,
    required String emoji,
    required bool removed,
    required String userId,
  }) {
    messages = messages.map((m) {
      if (m.message.id != messageId) return m;
      final reactions = List<Map<String, dynamic>>.from(m.reactions);
      final idx = reactions.indexWhere((r) => r['emoji'] == emoji);
      if (removed) {
        if (idx >= 0) {
          final count = ((reactions[idx]['count'] as num?)?.toInt() ?? 1) - 1;
          if (count <= 0) {
            reactions.removeAt(idx);
          } else {
            reactions[idx] = {...reactions[idx], 'count': count};
          }
        }
      } else if (idx >= 0) {
        final count = (reactions[idx]['count'] as num?)?.toInt() ?? 1;
        reactions[idx] = {...reactions[idx], 'count': count + 1};
      } else {
        reactions.add({'emoji': emoji, 'count': 1, 'userId': userId});
      }
      return m.copyWith(reactions: reactions);
    }).toList();
    notifyListeners();
  }

  MessageView? messageById(String? id) {
    if (id == null) return null;
    for (final m in messages) {
      if (m.message.id == id) return m;
    }
    return null;
  }

  int? indexOfMessageId(String id) {
    for (var i = 0; i < messages.length; i++) {
      if (messages[i].message.id == id) return i;
    }
    return null;
  }

  bool _isConversationMuted(String conversationId) {
    if (notifications?.settings.isConversationMuted(conversationId) == true) return true;
    for (final c in conversations) {
      if (c.conversation.id == conversationId) return c.membership.isMuted;
    }
    return false;
  }

  bool _conversationIsGroup(String conversationId) {
    for (final c in conversations) {
      if (c.conversation.id == conversationId) return c.conversation.type != 'direct';
    }
    return false;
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
          final me = meIdGetter?.call();
          if (me != null && view.message.senderId != me) {
            api.markDelivered(cid, [view.message.id]).then((_) {}, onError: (_) {});
            if (privacy?.sendReadReceipts ?? true) {
              api.markRead(cid, [view.message.id]).then((_) {}, onError: (_) {});
            }
          }
        } else {
          final me = meIdGetter?.call();
          if (me != null && view.message.senderId != me && notifications != null) {
            final muted = _isConversationMuted(cid);
            if (!muted) {
              final title = _titleFor(cid);
              final isGroup = _conversationIsGroup(cid);
              notifications!.showMessage(
                conversationId: cid,
                title: title,
                body: view.message.body.isEmpty ? 'New message' : view.message.body,
                id: notifications!.conversationNotifId(cid),
                messageId: view.message.id,
                isGroup: isGroup,
              );
            }
          }
        }
        loadConversations();
      }
      return;
    }

    if (type == 'message.edit') {
      if (payload is Map<String, dynamic>) {
        final view = MessageView.fromJson(
          payload['message'] is Map<String, dynamic> ? payload : {'message': payload},
        );
        if (activeId != null && view.message.conversationId == activeId) {
          _upsertMessage(view);
        }
      }
      return;
    }

    if (type == 'message.delete') {
      if (payload is Map<String, dynamic>) {
        final messageId = payload['messageId'] as String?;
        final scope = payload['scope'] as String? ?? 'everyone';
        final userId = payload['userId'] as String?;
        final me = meIdGetter?.call();
        if (messageId == null) return;
        if (scope == 'me' && userId != null && userId != me) return;
        messages = messages.map((m) {
          if (m.message.id != messageId) return m;
          if (scope == 'everyone') {
            return m.copyWith(
              message: m.message.copyWith(deletedForEveryone: true, body: ''),
              attachments: const [],
            );
          }
          return m.copyWith(deletedLocally: true);
        }).toList();
        notifyListeners();
      }
      return;
    }

    if (type == 'reaction') {
      if (payload is Map<String, dynamic>) {
        final messageId = payload['messageId'] as String?;
        final emoji = payload['emoji'] as String?;
        final removed = payload['removed'] as bool? ?? false;
        final userId = (payload['userId'] as String?) ?? '';
        if (messageId != null && emoji != null) {
          _applyReaction(messageId: messageId, emoji: emoji, removed: removed, userId: userId);
          final me = meIdGetter?.call();
          var cid = convId;
          if (cid == null) {
            for (final m in messages) {
              if (m.message.id == messageId) {
                cid = m.message.conversationId;
                break;
              }
            }
          }
          if (!removed &&
              me != null &&
              userId != me &&
              cid != null &&
              cid != activeId &&
              notifications != null &&
              !_isConversationMuted(cid)) {
            notifications!.showReaction(
              conversationId: cid,
              title: _titleFor(cid),
              body: 'Reacted $emoji',
            );
          }
        }
      }
      return;
    }

    if (type == 'receipt') {
      if (payload is Map<String, dynamic>) {
        final status = payload['status'] as String? ?? 'delivered';
        final ids = (payload['messageIds'] as List?)?.map((e) => e.toString()).toList() ?? const [];
        if (ids.isNotEmpty) _applyReceipt(ids, status);
      }
      return;
    }

    if (type == 'typing' || type == 'typing_status' || type == 'recording') {
      if (payload is Map<String, dynamic> && convId != null) {
        final uid = (payload['userId'] as String?) ?? (event['userId'] as String?);
        final isTyping = payload['isTyping'] as bool? ?? true;
        final isRecording = payload['isRecording'] as bool? ?? type == 'recording';
        if (uid == null) return;
        if (!isTyping && !isRecording) {
          _setActivity(convId, uid, ChatActivityKind.typing, clear: true);
        } else {
          _setActivity(
            convId,
            uid,
            isRecording ? ChatActivityKind.recording : ChatActivityKind.typing,
          );
        }
        // Keep legacy typingMap for inbox badges
        final list = List<String>.from(typingMap[convId] ?? const []);
        if (isTyping || isRecording) {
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

    if (type == 'pin') {
      if (activeId != null && convId == activeId) {
        loadPinned();
        if (payload is Map<String, dynamic>) {
          final messageId = payload['messageId'] as String?;
          final pinned = payload['pinned'] as bool? ?? true;
          if (messageId != null) {
            final cur = messageById(messageId);
            if (cur != null) {
              _upsertMessage(cur.copyWith(message: cur.message.copyWith(isPinned: pinned)));
            }
          }
        }
      }
      return;
    }

    if (type == 'conversation' || type == 'notification') {
      final action = payload is Map ? payload['action'] as String? : null;
      loadConversations();
      if (action == 'members_added' && convId != null && convId == activeId) {
        api.getConversation(convId).then((detail) {
          final idx = conversations.indexWhere((c) => c.conversation.id == convId);
          if (idx >= 0) {
            conversations = [...conversations]..[idx] = detail;
            notifyListeners();
          }
        }, onError: (_) {});
      }
    }

    if (type == 'call') {
      // Call overlay is handled by CallProvider; refresh inbox preview.
      loadConversations();
    }
  }

  @override
  void dispose() {
    _draftDebounce?.cancel();
    _activitySweep?.cancel();
    _highlightClear?.cancel();
    _connectivitySub?.cancel();
    socket.removeHandler(_onEvent);
    super.dispose();
  }
}
