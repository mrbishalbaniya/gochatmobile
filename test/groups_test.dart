import 'package:flutter_test/flutter_test.dart';
import 'package:pulse_chat/features/groups/domain/conversation_kind.dart';
import 'package:pulse_chat/features/groups/domain/group_permissions.dart';
import 'package:pulse_chat/features/groups/domain/member_role.dart';
import 'package:pulse_chat/features/groups/domain/mentions.dart';
import 'package:pulse_chat/features/groups/domain/moderation.dart';

void main() {
  group('ConversationKind', () {
    test('maps API types and channel alias to broadcast', () {
      expect(ConversationKind.fromApi('group').isMultiParty, isTrue);
      expect(ConversationKind.channel.apiType, 'broadcast');
      expect(ConversationKind.channel.isReadOnlyForMembers, isTrue);
      expect(ConversationKind.group.isReadOnlyForMembers, isFalse);
    });
  });

  group('GroupPermissions', () {
    test('channel members cannot post; admins can', () {
      final member = GroupPermissions.from(role: 'member', conversationType: 'broadcast');
      final admin = GroupPermissions.from(role: 'admin', conversationType: 'broadcast');
      expect(member.canSendMessages, isFalse);
      expect(admin.canSendMessages, isTrue);
      expect(admin.canAddMembers, isTrue);
    });

    test('group members can send; only staff can pin', () {
      final member = GroupPermissions.from(role: 'member', conversationType: 'group');
      final mod = GroupPermissions.from(role: 'moderator', conversationType: 'group');
      expect(member.canSendMessages, isTrue);
      expect(member.canPinMessages, isFalse);
      expect(mod.canPinMessages, isTrue);
    });
  });

  group('MentionParser', () {
    test('extracts usernames and everyone', () {
      expect(MentionParser.usernamesIn('hi @alice and @bob'), ['alice', 'bob']);
      expect(MentionParser.mentionsEveryone('hello @everyone'), isTrue);
      expect(
        MentionParser.isHighlight('ping @sam', myUsername: 'sam', myId: '1'),
        isTrue,
      );
    });
  });

  group('SpamGuard', () {
    test('blocks rapid duplicates', () {
      final g = SpamGuard(minInterval: const Duration(milliseconds: 200));
      expect(g.allowSend('hi'), isTrue);
      expect(g.allowSend('hi'), isFalse);
    });
  });

  group('MemberRole', () {
    test('ranks owner above admin', () {
      expect(MemberRole.owner.rank > MemberRole.admin.rank, isTrue);
      expect(MemberRole.fromApi('owner').label, 'Owner');
    });
  });
}
