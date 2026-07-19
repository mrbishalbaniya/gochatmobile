class User {
  User({
    required this.id,
    required this.email,
    required this.username,
    required this.displayName,
    this.avatarUrl,
    this.bio,
    this.role = 'user',
    this.lastSeenAt,
    this.presence,
  });

  final String id;
  final String email;
  final String username;
  final String displayName;
  final String? avatarUrl;
  final String? bio;
  final String role;
  final String? lastSeenAt;
  final String? presence;

  factory User.fromJson(Map<String, dynamic> j) => User(
        id: j['id'] as String,
        email: (j['email'] as String?) ?? '',
        username: (j['username'] as String?) ?? '',
        displayName: (j['displayName'] as String?) ?? '',
        avatarUrl: j['avatarUrl'] as String?,
        bio: j['bio'] as String?,
        role: (j['role'] as String?) ?? 'user',
        lastSeenAt: j['lastSeenAt'] as String?,
        presence: j['presence'] as String?,
      );
}

class AuthResponse {
  AuthResponse({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAt,
    required this.user,
  });

  final String accessToken;
  final String refreshToken;
  final String expiresAt;
  final User user;

  factory AuthResponse.fromJson(Map<String, dynamic> j) => AuthResponse(
        accessToken: j['accessToken'] as String,
        refreshToken: j['refreshToken'] as String,
        expiresAt: (j['expiresAt'] as String?) ?? '',
        user: User.fromJson(j['user'] as Map<String, dynamic>),
      );
}

class Conversation {
  Conversation({
    required this.id,
    required this.type,
    required this.title,
    this.description,
    this.avatarUrl,
    required this.createdBy,
    this.lastMessageAt,
    this.createdAt,
  });

  final String id;
  final String type;
  final String title;
  final String? description;
  final String? avatarUrl;
  final String createdBy;
  final String? lastMessageAt;
  final String? createdAt;

  factory Conversation.fromJson(Map<String, dynamic> j) => Conversation(
        id: j['id'] as String,
        type: (j['type'] as String?) ?? 'direct',
        title: (j['title'] as String?) ?? '',
        description: j['description'] as String?,
        avatarUrl: j['avatarUrl'] as String?,
        createdBy: (j['createdBy'] as String?) ?? '',
        lastMessageAt: j['lastMessageAt'] as String?,
        createdAt: j['createdAt'] as String?,
      );
}

class Membership {
  Membership({
    required this.conversationId,
    required this.userId,
    required this.role,
    this.isPinned = false,
    this.isMuted = false,
    this.isArchived = false,
    this.unreadCount = 0,
  });

  final String conversationId;
  final String userId;
  final String role;
  final bool isPinned;
  final bool isMuted;
  final bool isArchived;
  final int unreadCount;

  factory Membership.fromJson(Map<String, dynamic> j) => Membership(
        conversationId: (j['conversationId'] as String?) ?? '',
        userId: (j['userId'] as String?) ?? '',
        role: (j['role'] as String?) ?? 'member',
        isPinned: j['isPinned'] as bool? ?? false,
        isMuted: j['isMuted'] as bool? ?? false,
        isArchived: j['isArchived'] as bool? ?? false,
        unreadCount: (j['unreadCount'] as num?)?.toInt() ?? 0,
      );
}

class Message {
  Message({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.type,
    required this.body,
    this.replyToId,
    this.forwardedFrom,
    this.clientMessageId,
    required this.status,
    this.isEdited = false,
    this.editedAt,
    this.isPinned = false,
    this.deletedForEveryone = false,
    required this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String conversationId;
  final String senderId;
  final String type;
  final String body;
  final String? replyToId;
  final String? forwardedFrom;
  final String? clientMessageId;
  final String status;
  final bool isEdited;
  final String? editedAt;
  final bool isPinned;
  final bool deletedForEveryone;
  final String createdAt;
  final String? updatedAt;

  factory Message.fromJson(Map<String, dynamic> j) => Message(
        id: j['id'] as String,
        conversationId: (j['conversationId'] as String?) ?? '',
        senderId: (j['senderId'] as String?) ?? '',
        type: (j['type'] as String?) ?? 'text',
        body: (j['body'] as String?) ?? '',
        replyToId: j['replyToId'] as String?,
        forwardedFrom: j['forwardedFrom'] as String?,
        clientMessageId: j['clientMessageId'] as String?,
        status: (j['status'] as String?) ?? 'sent',
        isEdited: j['isEdited'] as bool? ?? false,
        editedAt: j['editedAt'] as String?,
        isPinned: j['isPinned'] as bool? ?? false,
        deletedForEveryone: j['deletedForEveryone'] as bool? ?? false,
        createdAt: (j['createdAt'] as String?) ?? DateTime.now().toIso8601String(),
        updatedAt: j['updatedAt'] as String?,
      );

  Message copyWith({
    String? status,
    String? body,
    bool? isEdited,
    String? editedAt,
    bool? isPinned,
    bool? deletedForEveryone,
  }) =>
      Message(
        id: id,
        conversationId: conversationId,
        senderId: senderId,
        type: type,
        body: body ?? this.body,
        replyToId: replyToId,
        forwardedFrom: forwardedFrom,
        clientMessageId: clientMessageId,
        status: status ?? this.status,
        isEdited: isEdited ?? this.isEdited,
        editedAt: editedAt ?? this.editedAt,
        isPinned: isPinned ?? this.isPinned,
        deletedForEveryone: deletedForEveryone ?? this.deletedForEveryone,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );
}

class MessageView {
  MessageView({
    required this.message,
    this.attachments = const [],
    this.reactions = const [],
    this.deletedLocally = false,
  });

  final Message message;
  final List<Map<String, dynamic>> attachments;
  final List<Map<String, dynamic>> reactions;
  final bool deletedLocally;

  bool get isGone => deletedLocally || message.deletedForEveryone;

  factory MessageView.fromJson(Map<String, dynamic> j) {
    final msg = j['message'] is Map<String, dynamic>
        ? Message.fromJson(j['message'] as Map<String, dynamic>)
        : Message.fromJson(j);
    return MessageView(
      message: msg,
      attachments: (j['attachments'] as List?)?.cast<Map<String, dynamic>>() ?? const [],
      reactions: (j['reactions'] as List?)?.cast<Map<String, dynamic>>() ?? const [],
    );
  }

  MessageView copyWith({
    Message? message,
    List<Map<String, dynamic>>? attachments,
    List<Map<String, dynamic>>? reactions,
    bool? deletedLocally,
  }) =>
      MessageView(
        message: message ?? this.message,
        attachments: attachments ?? this.attachments,
        reactions: reactions ?? this.reactions,
        deletedLocally: deletedLocally ?? this.deletedLocally,
      );
}

class ConversationView {
  ConversationView({
    required this.conversation,
    required this.membership,
    this.lastMessage,
    this.members = const [],
    this.peers = const [],
  });

  final Conversation conversation;
  final Membership membership;
  final Message? lastMessage;
  final List<Membership> members;
  final List<User> peers;

  factory ConversationView.fromJson(Map<String, dynamic> j) => ConversationView(
        conversation: Conversation.fromJson(j['conversation'] as Map<String, dynamic>),
        membership: Membership.fromJson(j['membership'] as Map<String, dynamic>),
        lastMessage: j['lastMessage'] is Map<String, dynamic>
            ? Message.fromJson(j['lastMessage'] as Map<String, dynamic>)
            : null,
        members: (j['members'] as List?)
                ?.map((e) => Membership.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
        peers: (j['peers'] as List?)?.map((e) => User.fromJson(e as Map<String, dynamic>)).toList() ??
            const [],
      );

  String displayTitle(String? meId) {
    final stored = conversation.title.trim();
    if (conversation.type == 'direct') {
      User? peer;
      for (final p in peers) {
        if (meId == null || p.id != meId) {
          peer = p;
          break;
        }
      }
      peer ??= peers.isNotEmpty ? peers.first : null;
      if (peer != null) {
        if (peer.displayName.isNotEmpty) return peer.displayName;
        if (peer.username.isNotEmpty) return peer.username;
      }
      return stored.isNotEmpty ? stored : 'Direct chat';
    }
    if (stored.isNotEmpty && stored.toLowerCase() != 'new group') return stored;
    if (peers.isNotEmpty) {
      return peers.map((p) => p.displayName.isNotEmpty ? p.displayName : p.username).join(', ');
    }
    switch (conversation.type) {
      case 'broadcast':
        return 'Broadcast';
      case 'private':
        return 'Private group';
      default:
        return stored.isNotEmpty ? stored : 'Group';
    }
  }

  String? displayAvatar(String? meId) {
    if (conversation.avatarUrl != null && conversation.avatarUrl!.isNotEmpty) {
      return conversation.avatarUrl;
    }
    if (conversation.type == 'direct' && peers.isNotEmpty) {
      User? peer;
      for (final p in peers) {
        if (meId == null || p.id != meId) {
          peer = p;
          break;
        }
      }
      peer ??= peers.first;
      return peer.avatarUrl;
    }
    return null;
  }
}

class ApiEnvelope<T> {
  ApiEnvelope({required this.success, this.data, this.error, this.meta});

  final bool success;
  final T? data;
  final ApiError? error;
  final Map<String, dynamic>? meta;

  factory ApiEnvelope.fromJson(Map<String, dynamic> j, T Function(dynamic)? parse) => ApiEnvelope(
        success: j['success'] as bool? ?? false,
        data: j['data'] == null || parse == null ? null : parse(j['data']),
        error: j['error'] is Map<String, dynamic>
            ? ApiError.fromJson(j['error'] as Map<String, dynamic>)
            : null,
        meta: j['meta'] is Map<String, dynamic> ? j['meta'] as Map<String, dynamic> : null,
      );
}

class ApiError {
  ApiError({this.code, this.message});

  final String? code;
  final String? message;

  factory ApiError.fromJson(Map<String, dynamic> j) => ApiError(
        code: j['code'] as String?,
        message: j['message'] as String?,
      );
}
