import 'dart:io';

import '../../../models/models.dart';
import '../../../services/api_client.dart';

/// Data-layer boundary for chat. Presentation talks to repositories, not HTTP.
class ChatRepository {
  ChatRepository(this._api);

  final ApiClient _api;

  Future<List<MessageView>> messages(String conversationId, {String? before, int limit = 50}) =>
      _api.listMessages(conversationId, before: before, limit: limit);

  Future<MessageView> sendText({
    required String conversationId,
    required String body,
    String? clientMessageId,
    String? replyToId,
  }) =>
      _api.sendMessage(
        conversationId,
        body: body,
        clientMessageId: clientMessageId,
        replyToId: replyToId,
      );

  Future<MessageView> uploadFile({
    required String conversationId,
    required File file,
    required String fileName,
    String? mimeType,
    String? body,
    String? type,
    int? durationMs,
    String? waveform,
  }) =>
      _api.uploadAttachment(
        conversationId,
        file: file,
        fileName: fileName,
        mimeType: mimeType,
        body: body,
        type: type,
        durationMs: durationMs,
        waveform: waveform,
      );

  Future<String?> getDraft(String id) => _api.getDraft(id);
  Future<void> saveDraft(String id, String body) => _api.saveDraft(id, body);
  Future<void> react(String messageId, String emoji, {bool remove = false}) =>
      _api.reactMessage(messageId, emoji, remove: remove);
  Future<MessageView> edit(String messageId, String body) => _api.editMessage(messageId, body);
  Future<void> delete(String messageId, {bool forEveryone = false}) =>
      _api.deleteMessage(messageId, forEveryone: forEveryone);
  Future<void> markRead(String conversationId, List<String> ids) => _api.markRead(conversationId, ids);
  Future<void> typing(String conversationId, bool isTyping) => _api.typing(conversationId, isTyping);
}
