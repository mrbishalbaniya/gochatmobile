/// Membership roles — backend today: owner | admin | member.
/// Extra roles are client-ready for future promote APIs.
enum MemberRole {
  owner,
  superAdmin,
  admin,
  moderator,
  member,
  guest,
  readOnly,
  unknown;

  static MemberRole fromApi(String? raw) {
    switch ((raw ?? '').toLowerCase()) {
      case 'owner':
        return MemberRole.owner;
      case 'super_admin':
      case 'superadmin':
        return MemberRole.superAdmin;
      case 'admin':
        return MemberRole.admin;
      case 'moderator':
      case 'mod':
        return MemberRole.moderator;
      case 'member':
        return MemberRole.member;
      case 'guest':
        return MemberRole.guest;
      case 'readonly':
      case 'read_only':
      case 'subscriber':
        return MemberRole.readOnly;
      default:
        return MemberRole.unknown;
    }
  }

  String get apiValue {
    switch (this) {
      case MemberRole.owner:
        return 'owner';
      case MemberRole.superAdmin:
        return 'super_admin';
      case MemberRole.admin:
        return 'admin';
      case MemberRole.moderator:
        return 'moderator';
      case MemberRole.member:
        return 'member';
      case MemberRole.guest:
        return 'guest';
      case MemberRole.readOnly:
        return 'readonly';
      case MemberRole.unknown:
        return 'member';
    }
  }

  String get label {
    switch (this) {
      case MemberRole.owner:
        return 'Owner';
      case MemberRole.superAdmin:
        return 'Super admin';
      case MemberRole.admin:
        return 'Admin';
      case MemberRole.moderator:
        return 'Moderator';
      case MemberRole.member:
        return 'Member';
      case MemberRole.guest:
        return 'Guest';
      case MemberRole.readOnly:
        return 'Subscriber';
      case MemberRole.unknown:
        return 'Member';
    }
  }

  int get rank {
    switch (this) {
      case MemberRole.owner:
        return 100;
      case MemberRole.superAdmin:
        return 90;
      case MemberRole.admin:
        return 80;
      case MemberRole.moderator:
        return 60;
      case MemberRole.member:
        return 40;
      case MemberRole.guest:
        return 20;
      case MemberRole.readOnly:
        return 10;
      case MemberRole.unknown:
        return 0;
    }
  }

  bool get isStaff => rank >= MemberRole.moderator.rank;
}

extension MemberRoleX on String {
  MemberRole get asMemberRole => MemberRole.fromApi(this);
}
