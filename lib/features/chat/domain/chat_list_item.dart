import '../../../models/models.dart';

/// Discriminated list rows for virtualized chat lists.
sealed class ChatListItem {
  const ChatListItem();
}

class ChatDateItem extends ChatListItem {
  const ChatDateItem(this.label, this.dayKey);
  final String label;
  final String dayKey;
}

class ChatUnreadItem extends ChatListItem {
  const ChatUnreadItem(this.count);
  final int count;
}

class ChatMessageItem extends ChatListItem {
  const ChatMessageItem({
    required this.view,
    required this.mine,
    required this.grouped,
    required this.showAvatar,
    this.senderName,
    this.senderRole,
    this.isSystemEvent = false,
    this.mentionHighlight = false,
  });

  final MessageView view;
  final bool mine;
  final bool grouped;
  final bool showAvatar;
  final String? senderName;
  final String? senderRole;
  final bool isSystemEvent;
  final bool mentionHighlight;
}

class ChatListBuilder {
  static List<ChatListItem> build({
    required List<MessageView> messages,
    required String meId,
    required bool isGroup,
    Map<String, String>? senderNames,
    Map<String, String>? senderRoles,
    int? firstUnreadIndex,
    String? myUsername,
  }) {
    if (messages.isEmpty) return const [];

    final out = <ChatListItem>[];
    for (var i = 0; i < messages.length; i++) {
      final view = messages[i];
      final prev = i > 0 ? messages[i - 1] : null;
      final showDate = prev == null || !_sameDay(prev.message.createdAt, view.message.createdAt);
      if (showDate) {
        out.add(ChatDateItem(_dateLabel(view.message.createdAt), _dayKey(view.message.createdAt)));
      }
      if (firstUnreadIndex != null && i == firstUnreadIndex) {
        final unread = messages.length - firstUnreadIndex;
        out.add(ChatUnreadItem(unread));
      }
      final mine = view.message.senderId == meId;
      final grouped = prev != null &&
          prev.message.senderId == view.message.senderId &&
          _sameDay(prev.message.createdAt, view.message.createdAt);
      final event = view.message.type == 'system' || view.message.body.startsWith('__event__:');
      out.add(
        ChatMessageItem(
          view: view,
          mine: mine,
          grouped: grouped,
          showAvatar: isGroup && !mine && !grouped && !event,
          senderName: (isGroup && !mine && !grouped && !event)
              ? (senderNames == null ? null : senderNames[view.message.senderId])
              : null,
          senderRole: (isGroup && !mine && !grouped && !event && senderRoles != null)
              ? senderRoles[view.message.senderId]
              : null,
          isSystemEvent: event,
          mentionHighlight: !mine &&
              myUsername != null &&
              (view.message.body.toLowerCase().contains('@${myUsername.toLowerCase()}') ||
                  view.message.body.toLowerCase().contains('@everyone')),
        ),
      );
    }
    return out;
  }

  static bool _sameDay(String a, String b) {
    try {
      final da = DateTime.parse(a).toLocal();
      final db = DateTime.parse(b).toLocal();
      return da.year == db.year && da.month == db.month && da.day == db.day;
    } catch (_) {
      return false;
    }
  }

  static String _dayKey(String iso) {
    try {
      final d = DateTime.parse(iso).toLocal();
      return '${d.year}-${d.month}-${d.day}';
    } catch (_) {
      return iso;
    }
  }

  static String _dateLabel(String iso) {
    try {
      final d = DateTime.parse(iso).toLocal();
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final day = DateTime(d.year, d.month, d.day);
      if (day == today) return 'Today';
      if (day == today.subtract(const Duration(days: 1))) return 'Yesterday';
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      ];
      return '${d.day} ${months[d.month - 1]} ${d.year}';
    } catch (_) {
      return '';
    }
  }
}
