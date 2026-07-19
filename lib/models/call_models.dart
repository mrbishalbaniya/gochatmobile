export '../features/calls/domain/call_lifecycle.dart';

class CallInfo {
  CallInfo({
    required this.id,
    this.conversationId,
    required this.initiatorId,
    required this.callType,
    required this.status,
    this.isGroup = false,
  });

  final String id;
  final String? conversationId;
  final String initiatorId;
  final String callType; // audio | video
  final String status;
  final bool isGroup;

  factory CallInfo.fromJson(Map<String, dynamic> j) => CallInfo(
        id: j['id'] as String,
        conversationId: j['conversationId'] as String?,
        initiatorId: (j['initiatorId'] as String?) ?? '',
        callType: (j['callType'] as String?) ?? 'audio',
        status: (j['status'] as String?) ?? 'ringing',
        isGroup: j['isGroup'] as bool? ?? false,
      );
}

class CallParticipant {
  CallParticipant({
    required this.userId,
    this.status = 'ringing',
    this.muted = false,
    this.cameraOn = false,
    this.screenShare = false,
    this.raisedHand = false,
  });

  final String userId;
  final String status;
  final bool muted;
  final bool cameraOn;
  final bool screenShare;
  final bool raisedHand;

  factory CallParticipant.fromJson(Map<String, dynamic> j) => CallParticipant(
        userId: (j['userId'] as String?) ?? '',
        status: (j['status'] as String?) ?? 'ringing',
        muted: j['muted'] as bool? ?? false,
        cameraOn: j['cameraOn'] as bool? ?? false,
        screenShare: j['screenShare'] as bool? ?? false,
        raisedHand: j['raisedHand'] as bool? ?? false,
      );

  CallParticipant copyWith({
    String? status,
    bool? muted,
    bool? cameraOn,
    bool? screenShare,
    bool? raisedHand,
  }) =>
      CallParticipant(
        userId: userId,
        status: status ?? this.status,
        muted: muted ?? this.muted,
        cameraOn: cameraOn ?? this.cameraOn,
        screenShare: screenShare ?? this.screenShare,
        raisedHand: raisedHand ?? this.raisedHand,
      );
}

class CallView {
  CallView({required this.call, this.participants = const [], this.joinedExisting = false});

  final CallInfo call;
  final List<CallParticipant> participants;
  final bool joinedExisting;

  factory CallView.fromJson(Map<String, dynamic> j) => CallView(
        call: CallInfo.fromJson(j['call'] as Map<String, dynamic>),
        participants: (j['participants'] as List?)
                ?.map((e) => CallParticipant.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
        joinedExisting: j['joinedExisting'] as bool? ?? false,
      );

  String? otherUserId(String me) {
    for (final p in participants) {
      if (p.userId != me) return p.userId;
    }
    return null;
  }

  List<String> otherUserIds(String me) =>
      participants.where((p) => p.userId != me).map((p) => p.userId).toList();

  bool amInvited(String me) => participants.any((p) => p.userId == me);

  int get activeParticipantCount =>
      participants.where((p) => p.status == 'joined' || p.status == 'active' || p.status == 'connected').length;
}

class IceServer {
  IceServer({required this.urls, this.username, this.credential});

  final List<String> urls;
  final String? username;
  final String? credential;

  factory IceServer.fromJson(Map<String, dynamic> j) {
    final urls = j['urls'];
    return IceServer(
      urls: urls is List ? urls.map((e) => e.toString()).toList() : [urls.toString()],
      username: j['username'] as String?,
      credential: j['credential'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
        'urls': urls.length == 1 ? urls.first : urls,
        if (username != null) 'username': username,
        if (credential != null) 'credential': credential,
      };
}
