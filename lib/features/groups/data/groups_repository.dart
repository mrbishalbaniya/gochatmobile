import '../../../models/models.dart';
import '../../../services/api_client.dart';
import '../domain/conversation_kind.dart';
import '../domain/group_models.dart';

class GroupsRepository {
  GroupsRepository(this._api);

  final ApiClient _api;

  Future<ConversationView> create({
    required ConversationKind kind,
    required String title,
    String? description,
    List<String> memberIds = const [],
    bool isTemporary = false,
  }) {
    return _api.createConversation(
      type: kind.apiType,
      title: title.trim().isEmpty ? kind.label : title.trim(),
      description: description?.trim().isEmpty == true ? null : description?.trim(),
      memberIds: memberIds,
      isTemporary: isTemporary || kind == ConversationKind.temporary,
    );
  }

  Future<ConversationView> get(String id) => _api.getConversation(id);

  Future<void> addMembers(String conversationId, List<String> memberIds) =>
      _api.addMembers(conversationId, memberIds);

  Future<void> mute(String id, bool value) => _api.mute(id, value);

  Future<void> archive(String id, bool value) => _api.archive(id, value);

  Future<void> pinInInbox(String id, bool value) => _api.pinConversation(id, value);

  Future<void> clearHistory(String id) => _api.clearHistory(id);

  Future<List<User>> searchUsers(String q) => _api.searchUsers(q);

  GroupInviteDraft draftInvite(String conversationId) {
    final code = conversationId.replaceAll('-', '').substring(0, 10);
    return GroupInviteDraft(
      conversationId: conversationId,
      code: code,
      expiresAt: DateTime.now().toUtc().add(const Duration(days: 7)),
    );
  }
}
