/// Conversation kinds supported by the backend today + future-ready aliases.
enum ConversationKind {
  direct,
  group,
  broadcast,
  channel,
  community,
  privateGroup,
  temporary,
  self,
  unknown;

  /// Maps API `type` strings (and UI aliases) onto a kind.
  static ConversationKind fromApi(String? type) {
    switch ((type ?? '').toLowerCase()) {
      case 'direct':
        return ConversationKind.direct;
      case 'group':
        return ConversationKind.group;
      case 'broadcast':
        return ConversationKind.broadcast;
      case 'channel':
        return ConversationKind.channel;
      case 'community':
        return ConversationKind.community;
      case 'private':
        return ConversationKind.privateGroup;
      case 'temporary':
        return ConversationKind.temporary;
      case 'self':
        return ConversationKind.self;
      default:
        return ConversationKind.unknown;
    }
  }

  /// Value sent to POST /conversations (backend allowlist).
  String get apiType {
    switch (this) {
      case ConversationKind.direct:
        return 'direct';
      case ConversationKind.group:
      case ConversationKind.community:
      case ConversationKind.channel:
        // Channels use broadcast semantics until a dedicated type exists.
        return this == ConversationKind.channel ? 'broadcast' : 'group';
      case ConversationKind.broadcast:
        return 'broadcast';
      case ConversationKind.privateGroup:
        return 'private';
      case ConversationKind.temporary:
        return 'temporary';
      case ConversationKind.self:
        return 'self';
      case ConversationKind.unknown:
        return 'group';
    }
  }

  bool get isMultiParty =>
      this == ConversationKind.group ||
      this == ConversationKind.broadcast ||
      this == ConversationKind.channel ||
      this == ConversationKind.community ||
      this == ConversationKind.privateGroup;

  bool get isReadOnlyForMembers =>
      this == ConversationKind.broadcast || this == ConversationKind.channel;

  String get label {
    switch (this) {
      case ConversationKind.direct:
        return 'Direct';
      case ConversationKind.group:
        return 'Group';
      case ConversationKind.broadcast:
        return 'Broadcast';
      case ConversationKind.channel:
        return 'Channel';
      case ConversationKind.community:
        return 'Community';
      case ConversationKind.privateGroup:
        return 'Private group';
      case ConversationKind.temporary:
        return 'Temporary';
      case ConversationKind.self:
        return 'Saved';
      case ConversationKind.unknown:
        return 'Chat';
    }
  }
}
