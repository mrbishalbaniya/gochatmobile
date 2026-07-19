import '../../../models/call_models.dart';

/// Full call record from GET /calls history.
class CallRecord {
  CallRecord({
    required this.id,
    required this.initiatorId,
    required this.callType,
    required this.status,
    this.conversationId,
    this.startedAt,
    this.endedAt,
    this.durationSec = 0,
    this.isGroup = false,
  });

  final String id;
  final String? conversationId;
  final String initiatorId;
  final String callType;
  final String status;
  final String? startedAt;
  final String? endedAt;
  final int durationSec;
  final bool isGroup;

  factory CallRecord.fromJson(Map<String, dynamic> j) => CallRecord(
        id: j['id'] as String,
        conversationId: j['conversationId'] as String?,
        initiatorId: (j['initiatorId'] as String?) ?? '',
        callType: (j['callType'] as String?) ?? 'audio',
        status: (j['status'] as String?) ?? '',
        startedAt: j['startedAt'] as String?,
        endedAt: j['endedAt'] as String?,
        durationSec: (j['durationSec'] as num?)?.toInt() ?? 0,
        isGroup: j['isGroup'] as bool? ?? false,
      );

  bool get isMissed => status == 'missed';
  bool get isVideo => callType == 'video';

  /// Direction relative to [meId].
  String direction(String meId) {
    if (isMissed) return 'missed';
    if (initiatorId == meId) return 'outgoing';
    return 'incoming';
  }
}

class MissedCallRecord {
  MissedCallRecord({
    required this.id,
    required this.callId,
    required this.userId,
    required this.fromUser,
    this.seen = false,
    this.createdAt,
  });

  final String id;
  final String callId;
  final String userId;
  final String fromUser;
  final bool seen;
  final String? createdAt;

  factory MissedCallRecord.fromJson(Map<String, dynamic> j) => MissedCallRecord(
        id: j['id'] as String,
        callId: (j['callId'] as String?) ?? '',
        userId: (j['userId'] as String?) ?? '',
        fromUser: (j['fromUser'] as String?) ?? '',
        seen: j['seen'] as bool? ?? false,
        createdAt: j['createdAt'] as String?,
      );
}

/// Local display model combining API history + peer names.
class CallHistoryItem {
  CallHistoryItem({
    required this.record,
    this.peerName,
    this.peerId,
  });

  final CallRecord record;
  final String? peerName;
  final String? peerId;
}

/// Re-export CallView helpers for feature layer.
typedef ActiveCallView = CallView;
