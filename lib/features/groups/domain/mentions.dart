import 'member_role.dart';

/// Mention suggestion kinds for @ autocomplete.
enum MentionKind { user, everyone, admins, moderators }

class MentionSuggestion {
  MentionSuggestion({
    required this.kind,
    required this.insertText,
    required this.label,
    this.userId,
    this.subtitle,
    this.role,
  });

  final MentionKind kind;
  final String insertText;
  final String label;
  final String? userId;
  final String? subtitle;
  final MemberRole? role;
}

class MentionParser {
  static final _mentionRe = RegExp(r'@([A-Za-z0-9_\.]+)');

  static List<String> usernamesIn(String text) =>
      _mentionRe.allMatches(text).map((m) => m.group(1)!.toLowerCase()).toList();

  static bool mentionsEveryone(String text) =>
      text.toLowerCase().contains('@everyone') || text.toLowerCase().contains('@all');

  static bool isHighlight(String body, {required String? myUsername, required String? myId}) {
    if (myUsername != null && body.toLowerCase().contains('@${myUsername.toLowerCase()}')) {
      return true;
    }
    if (mentionsEveryone(body)) return true;
    return false;
  }
}
