import '../../../models/models.dart';
import 'conversation_kind.dart';
import 'group_permissions.dart';
import 'member_role.dart';

/// Convenience view over [ConversationView] for group/channel UX.
class GroupSnapshot {
  GroupSnapshot(this.view);

  final ConversationView view;

  Conversation get conversation => view.conversation;
  Membership get membership => view.membership;
  ConversationKind get kind => ConversationKind.fromApi(conversation.type);
  MemberRole get myRole => MemberRole.fromApi(membership.role);
  GroupPermissions get permissions => GroupPermissions(role: myRole, kind: kind);

  bool get isMultiParty => kind.isMultiParty;
  int get memberCount => view.members.isNotEmpty ? view.members.length : view.peers.length + 1;

  MemberRole roleOf(String userId) {
    for (final m in view.members) {
      if (m.userId == userId) return MemberRole.fromApi(m.role);
    }
    if (userId == conversation.createdBy) return MemberRole.owner;
    return MemberRole.member;
  }

  User? peerById(String userId) {
    for (final p in view.peers) {
      if (p.id == userId) return p;
    }
    return null;
  }

  List<GroupMember> membersResolved({User? me}) {
    final byId = <String, GroupMember>{};
    for (final m in view.members) {
      final user = peerById(m.userId) ??
          (me != null && me.id == m.userId
              ? me
              : User(
                  id: m.userId,
                  email: '',
                  username: m.userId.length <= 8 ? m.userId : m.userId.substring(0, 8),
                  displayName: 'Member',
                ));
      byId[m.userId] = GroupMember(user: user, role: MemberRole.fromApi(m.role), membership: m);
    }
    for (final p in view.peers) {
      byId.putIfAbsent(
        p.id,
        () => GroupMember(user: p, role: roleOf(p.id), membership: null),
      );
    }
    if (me != null) {
      byId.putIfAbsent(
        me.id,
        () => GroupMember(user: me, role: myRole, membership: membership),
      );
    }
    final list = byId.values.toList()
      ..sort((a, b) {
        final r = b.role.rank.compareTo(a.role.rank);
        if (r != 0) return r;
        return a.user.displayName.toLowerCase().compareTo(b.user.displayName.toLowerCase());
      });
    return list;
  }
}

class GroupMember {
  GroupMember({
    required this.user,
    required this.role,
    this.membership,
  });

  final User user;
  final MemberRole role;
  final Membership? membership;
}

/// Local invite-link model (secure invite APIs can plug in later).
class GroupInviteDraft {
  GroupInviteDraft({
    required this.conversationId,
    required this.code,
    this.expiresAt,
    this.requireApproval = false,
  });

  final String conversationId;
  final String code;
  final DateTime? expiresAt;
  final bool requireApproval;

  String get deepLink => 'pulse://join/$code';
}
