import 'package:flutter/material.dart';

import '../../../../theme/pulse_theme.dart';
import '../../../../widgets/common.dart';
import 'chat_chrome.dart';

class ChatThreadAppBar extends StatelessWidget implements PreferredSizeWidget {
  const ChatThreadAppBar({
    super.key,
    required this.title,
    required this.avatarUrl,
    required this.subtitle,
    required this.typing,
    required this.online,
    required this.searchOpen,
    required this.searchController,
    required this.onBack,
    required this.onVoiceCall,
    required this.onVideoCall,
    required this.onToggleSearch,
    required this.onSearchChanged,
    required this.onMenu,
    this.verified = false,
    this.isGroup = false,
  });

  final String title;
  final String? avatarUrl;
  final String subtitle;
  final bool typing;
  final bool online;
  final bool searchOpen;
  final bool verified;
  final bool isGroup;
  final TextEditingController searchController;
  final VoidCallback onBack;
  final VoidCallback onVoiceCall;
  final VoidCallback onVideoCall;
  final VoidCallback onToggleSearch;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String> onMenu;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final chat = ChatColors.of(context);

    if (searchOpen) {
      return AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: onToggleSearch,
        ),
        title: TextField(
          controller: searchController,
          autofocus: true,
          onChanged: onSearchChanged,
          decoration: const InputDecoration(
            hintText: 'Search in conversation',
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.close_rounded),
            onPressed: () {
              searchController.clear();
              onSearchChanged('');
              onToggleSearch();
            },
          ),
        ],
      );
    }

    return AppBar(
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_rounded),
        onPressed: onBack,
      ),
      titleSpacing: 0,
      title: InkWell(
        onTap: () => onMenu('profile'),
        borderRadius: BorderRadius.circular(12),
        child: Row(
          children: [
            Stack(
              children: [
                PulseAvatar(name: title, url: avatarUrl, size: 38),
                if (online)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 11,
                      height: 11,
                      decoration: BoxDecoration(
                        color: chat.online,
                        shape: BoxShape.circle,
                        border: Border.all(color: scheme.surface, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                      ),
                      if (verified) ...[
                        const SizedBox(width: 4),
                        Icon(Icons.verified_rounded, size: 16, color: scheme.primary),
                      ],
                    ],
                  ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: typing
                        ? Row(
                            key: const ValueKey('typing'),
                            children: [
                              Text(
                                'typing',
                                style: TextStyle(fontSize: 12, color: scheme.primary),
                              ),
                              const SizedBox(width: 4),
                              TypingDots(color: scheme.primary),
                            ],
                          )
                        : Text(
                            key: const ValueKey('sub'),
                            subtitle,
                            style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        IconButton(
          tooltip: 'Voice call',
          icon: const Icon(Icons.call_outlined),
          onPressed: onVoiceCall,
        ),
        IconButton(
          tooltip: 'Video call',
          icon: const Icon(Icons.videocam_outlined),
          onPressed: onVideoCall,
        ),
        IconButton(
          tooltip: 'Search',
          icon: const Icon(Icons.search_rounded),
          onPressed: onToggleSearch,
        ),
        PopupMenuButton<String>(
          onSelected: onMenu,
          itemBuilder: (_) => [
            PopupMenuItem(
              value: 'profile',
              child: Text(isGroup ? 'Group info' : 'View profile'),
            ),
            if (isGroup) const PopupMenuItem(value: 'members', child: Text('Members')),
            const PopupMenuItem(value: 'mute', child: Text('Mute')),
            const PopupMenuItem(value: 'archive', child: Text('Archive')),
            if (!isGroup) const PopupMenuItem(value: 'block', child: Text('Block')),
            const PopupMenuItem(value: 'report', child: Text('Report')),
            const PopupMenuItem(value: 'clear', child: Text('Clear chat')),
            const PopupMenuItem(value: 'export', child: Text('Export chat')),
            const PopupMenuItem(value: 'media', child: Text('Media')),
            const PopupMenuItem(value: 'wallpaper', child: Text('Wallpaper')),
            const PopupMenuItem(value: 'disappearing', child: Text('Disappearing messages')),
            const PopupMenuItem(value: 'notifications', child: Text('Notifications')),
            const PopupMenuItem(value: 'theme', child: Text('Toggle light / dark')),
          ],
        ),
      ],
    );
  }
}

class ChatSelectionBar extends StatelessWidget implements PreferredSizeWidget {
  const ChatSelectionBar({
    super.key,
    required this.count,
    required this.onClose,
    required this.onCopy,
    required this.onDelete,
    required this.onForward,
  });

  final int count;
  final VoidCallback onClose;
  final VoidCallback onCopy;
  final VoidCallback onDelete;
  final VoidCallback onForward;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      leading: IconButton(icon: const Icon(Icons.close_rounded), onPressed: onClose),
      title: Text('$count selected'),
      actions: [
        IconButton(tooltip: 'Copy', icon: const Icon(Icons.copy_rounded), onPressed: onCopy),
        IconButton(tooltip: 'Forward', icon: const Icon(Icons.shortcut_rounded), onPressed: onForward),
        IconButton(tooltip: 'Delete', icon: const Icon(Icons.delete_outline_rounded), onPressed: onDelete),
      ],
    );
  }
}
