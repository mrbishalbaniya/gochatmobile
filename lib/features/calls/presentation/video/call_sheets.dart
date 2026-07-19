import 'package:flutter/material.dart';

import '../../../../models/call_models.dart';
import 'video_call_theme.dart';

class CallNetworkBanner extends StatelessWidget {
  const CallNetworkBanner({
    super.key,
    required this.quality,
    required this.reconnecting,
    this.message,
  });

  final CallNetworkQuality quality;
  final bool reconnecting;
  final String? message;

  @override
  Widget build(BuildContext context) {
    if (!reconnecting && quality != CallNetworkQuality.poor && message == null) {
      return const SizedBox.shrink();
    }
    final text = message ??
        (reconnecting
            ? 'Reconnecting… recovering media'
            : quality == CallNetworkQuality.poor
                ? 'Poor connection — video quality may drop'
                : '');
    if (text.isEmpty) return const SizedBox.shrink();

    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.only(top: 88),
          child: AnimatedOpacity(
            opacity: 1,
            duration: const Duration(milliseconds: 200),
            child: Material(
              color: Colors.transparent,
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 24),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: VideoCallTheme.warn.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: VideoCallTheme.softShadow,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (reconnecting)
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black87),
                      )
                    else
                      const Icon(Icons.signal_cellular_connected_no_internet_4_bar_rounded, size: 16, color: Colors.black87),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        text,
                        style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> showParticipantsSheet(BuildContext context, {required List<CallParticipant> participants, required String Function(String) nameOf}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: VideoCallTheme.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    builder: (ctx) {
      return SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(8, 12, 8, 24),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(12, 4, 12, 12),
              child: Text('Participants', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
            ),
            for (final p in participants)
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: VideoCallTheme.controlActive.withValues(alpha: 0.3),
                  child: Text(nameOf(p.userId).isNotEmpty ? nameOf(p.userId)[0].toUpperCase() : '?'),
                ),
                title: Text(nameOf(p.userId), style: const TextStyle(color: Colors.white)),
                subtitle: Text(
                  [
                    p.muted ? 'Muted' : 'Mic on',
                    p.cameraOn ? 'Camera on' : 'Camera off',
                    if (p.raisedHand) 'Hand raised',
                  ].join(' · '),
                  style: const TextStyle(color: Colors.white54),
                ),
                trailing: Icon(
                  p.cameraOn ? Icons.videocam_rounded : Icons.videocam_off_rounded,
                  color: Colors.white54,
                ),
              ),
          ],
        ),
      );
    },
  );
}

Future<String?> showVideoMoreMenu(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: VideoCallTheme.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    builder: (ctx) {
      final items = <(String, IconData, String)>[
        ('invite', Icons.person_add_alt_1_rounded, 'Invite participant'),
        ('link', Icons.link_rounded, 'Share call link'),
        ('captions', Icons.closed_caption_rounded, 'Toggle captions'),
        ('blur', Icons.blur_on_rounded, 'Background blur'),
        ('beauty', Icons.face_retouching_natural_rounded, 'Beauty mode'),
        ('bg', Icons.wallpaper_rounded, 'Virtual background'),
        ('hold', Icons.pause_circle_outline_rounded, 'Hold / resume'),
        ('audio', Icons.call_rounded, 'Switch to voice'),
        ('report', Icons.flag_outlined, 'Report issue'),
        ('settings', Icons.settings_outlined, 'Call settings'),
      ];
      return SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final item in items)
              ListTile(
                leading: Icon(item.$2, color: Colors.white70),
                title: Text(item.$3, style: const TextStyle(color: Colors.white)),
                onTap: () => Navigator.pop(ctx, item.$1),
              ),
          ],
        ),
      );
    },
  );
}
