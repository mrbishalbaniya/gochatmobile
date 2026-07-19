/// Rich composer/activity state for typing indicators.
enum ChatActivityKind {
  typing,
  recording,
  choosingSticker,
  uploadingImage,
  uploadingVideo,
  uploadingFile,
}

class ChatActivity {
  const ChatActivity({
    required this.userId,
    required this.kind,
    required this.updatedAt,
  });

  final String userId;
  final ChatActivityKind kind;
  final DateTime updatedAt;

  bool get isExpired => DateTime.now().difference(updatedAt) > const Duration(seconds: 6);
}

class TypingCopy {
  /// Builds WhatsApp-style typing lines for 1..N users.
  static String format({
    required List<ChatActivity> activities,
    required Map<String, String> names,
    String? meId,
  }) {
    final live = activities.where((a) => !a.isExpired && a.userId != meId).toList();
    if (live.isEmpty) return '';

    String verb(ChatActivityKind k) {
      switch (k) {
        case ChatActivityKind.recording:
          return 'recording voice…';
        case ChatActivityKind.choosingSticker:
          return 'choosing a sticker…';
        case ChatActivityKind.uploadingImage:
          return 'uploading image…';
        case ChatActivityKind.uploadingVideo:
          return 'uploading video…';
        case ChatActivityKind.uploadingFile:
          return 'uploading file…';
        case ChatActivityKind.typing:
          return 'typing…';
      }
    }

    if (live.length == 1) {
      final a = live.first;
      final name = names[a.userId] ?? 'Someone';
      return '$name is ${verb(a.kind)}';
    }

    // Prefer same kind if shared, else generic typing.
    final kinds = live.map((e) => e.kind).toSet();
    final shared = kinds.length == 1 ? kinds.first : ChatActivityKind.typing;
    if (live.length == 2) {
      final a = names[live[0].userId] ?? 'Someone';
      final b = names[live[1].userId] ?? 'Someone';
      return '$a and $b are ${verb(shared)}';
    }
    return '${live.length} people are ${verb(shared)}';
  }
}

class PresenceCopy {
  static String label({
    required String? presence,
    String? lastSeenAt,
    bool hideLastSeen = false,
  }) {
    final p = (presence ?? '').toLowerCase();
    switch (p) {
      case 'online':
        return 'Online now';
      case 'away':
        return 'Away';
      case 'busy':
        return 'Busy';
      case 'dnd':
      case 'do_not_disturb':
        return 'Do not disturb';
      case 'invisible':
        return hideLastSeen ? '' : 'Offline';
      case 'offline':
      default:
        break;
    }
    if (hideLastSeen) return 'Offline';
    if (lastSeenAt == null || lastSeenAt.isEmpty) return 'Offline';
    try {
      final d = DateTime.parse(lastSeenAt).toLocal();
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final day = DateTime(d.year, d.month, d.day);
      final time = _hm(d);
      if (now.difference(d).inMinutes < 2) return 'Last seen recently';
      if (day == today) return 'Last seen today $time';
      if (day == today.subtract(const Duration(days: 1))) return 'Last seen yesterday $time';
      if (now.difference(d).inDays < 7) {
        const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
        return 'Last seen ${days[d.weekday - 1]} $time';
      }
      return 'Last seen ${d.day}/${d.month}/${d.year}';
    } catch (_) {
      return 'Offline';
    }
  }

  static bool isOnlineDot(String? presence) {
    final p = (presence ?? '').toLowerCase();
    return p == 'online';
  }

  static String _hm(DateTime d) {
    final h = d.hour;
    final m = d.minute.toString().padLeft(2, '0');
    final am = h < 12;
    final h12 = h % 12 == 0 ? 12 : h % 12;
    return '$h12:$m ${am ? 'AM' : 'PM'}';
  }
}
