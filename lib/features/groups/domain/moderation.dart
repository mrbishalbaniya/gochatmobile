import '../domain/member_role.dart';

/// Moderation actions — wired to existing delete/mute/block APIs where available.
enum ModerationAction {
  deleteMessage,
  deleteForEveryone,
  muteMember,
  temporaryMute,
  banMember,
  temporaryBan,
  warnMember,
  reportMessage,
  reportMember,
}

class ModerationManager {
  const ModerationManager();

  bool canPerform(ModerationAction action, MemberRole actor) {
    switch (action) {
      case ModerationAction.deleteMessage:
      case ModerationAction.deleteForEveryone:
      case ModerationAction.warnMember:
      case ModerationAction.reportMessage:
      case ModerationAction.reportMember:
        return actor.rank >= MemberRole.moderator.rank || action == ModerationAction.reportMessage || action == ModerationAction.reportMember;
      case ModerationAction.muteMember:
      case ModerationAction.temporaryMute:
        return actor.rank >= MemberRole.moderator.rank;
      case ModerationAction.banMember:
      case ModerationAction.temporaryBan:
        return actor.rank >= MemberRole.admin.rank;
    }
  }
}

/// Client-side flood / duplicate guards (server rate limits still apply).
class SpamGuard {
  SpamGuard({this.minInterval = const Duration(milliseconds: 350)});

  final Duration minInterval;
  DateTime? _lastSend;
  String? _lastBody;

  bool allowSend(String body) {
    final now = DateTime.now();
    if (_lastSend != null && now.difference(_lastSend!) < minInterval) {
      return false;
    }
    if (_lastBody != null && _lastBody == body && now.difference(_lastSend!) < const Duration(seconds: 2)) {
      return false;
    }
    _lastSend = now;
    _lastBody = body;
    return true;
  }
}
