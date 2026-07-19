/// System / membership events shown as centered timeline chips.
enum GroupEventKind {
  memberJoined,
  memberLeft,
  memberRemoved,
  adminPromoted,
  adminDemoted,
  ownershipTransferred,
  photoChanged,
  renamed,
  descriptionChanged,
  inviteUpdated,
  created,
  unknown,
}

class GroupEvent {
  GroupEvent({
    required this.kind,
    required this.label,
    this.actorName,
    this.targetName,
  });

  final GroupEventKind kind;
  final String label;
  final String? actorName;
  final String? targetName;

  /// Best-effort parse from message type/body until dedicated system messages exist.
  static GroupEvent? tryParse({required String type, required String body}) {
    final t = type.toLowerCase();
    if (t == 'system' || t == 'event' || t == 'group_event') {
      return GroupEvent(kind: GroupEventKind.unknown, label: body.isEmpty ? 'Group update' : body);
    }
    // Structured local event encoding: __event__:kind:text
    if (body.startsWith('__event__:')) {
      final parts = body.split(':');
      final kindName = parts.length > 1 ? parts[1] : 'unknown';
      final text = parts.length > 2 ? parts.sublist(2).join(':') : body;
      final kind = GroupEventKind.values.firstWhere(
        (e) => e.name == kindName,
        orElse: () => GroupEventKind.unknown,
      );
      return GroupEvent(kind: kind, label: text);
    }
    return null;
  }
}
