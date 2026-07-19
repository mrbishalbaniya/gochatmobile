import 'conversation_kind.dart';
import 'member_role.dart';

/// Role-based permission checks for groups / channels / broadcasts.
class GroupPermissions {
  const GroupPermissions({
    required this.role,
    required this.kind,
  });

  final MemberRole role;
  final ConversationKind kind;

  factory GroupPermissions.from({
    required String? role,
    required String? conversationType,
  }) =>
      GroupPermissions(
        role: MemberRole.fromApi(role),
        kind: ConversationKind.fromApi(conversationType),
      );

  bool get isOwner => role == MemberRole.owner;
  bool get isAdmin => role.rank >= MemberRole.admin.rank;
  bool get isModerator => role.rank >= MemberRole.moderator.rank;

  bool get canSendMessages {
    if (kind.isReadOnlyForMembers) return isAdmin;
    if (role == MemberRole.readOnly || role == MemberRole.guest) return false;
    return true;
  }

  bool get canSendMedia => canSendMessages;
  bool get canSendVoice => canSendMessages;
  bool get canSendDocuments => canSendMessages;
  bool get canCreatePolls => canSendMessages && role.rank >= MemberRole.member.rank;

  bool get canPinMessages => isModerator;
  bool get canEditGroupInfo => isAdmin;
  bool get canAddMembers => isAdmin && kind.isMultiParty;
  bool get canRemoveMembers => isAdmin;
  bool get canDeleteMessages => isModerator;
  bool get canMentionEveryone => isAdmin;
  bool get canStartCalls => role.rank >= MemberRole.member.rank && !kind.isReadOnlyForMembers;
  bool get canModerate => isModerator;
  bool get canReact => true;
  bool get canShare => true;
}
