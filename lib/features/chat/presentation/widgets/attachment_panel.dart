import 'package:flutter/material.dart';

import '../../media/attachment_kind.dart';

typedef AttachmentAction = void Function(AttachmentPanelAction action);

enum AttachmentPanelAction {
  camera,
  gallery,
  video,
  document,
  audio,
  location,
  liveLocation,
  contact,
  gif,
  sticker,
  poll,
  qr,
}

/// Premium expandable attachment tray (WhatsApp-style grid).
class AttachmentPanel {
  const AttachmentPanel._();

  static Future<void> show(BuildContext context, {required AttachmentAction onAction}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final scheme = Theme.of(ctx).colorScheme;
        final items = <(AttachmentPanelAction, IconData, String, Color)>[
          (AttachmentPanelAction.camera, Icons.photo_camera_rounded, 'Camera', const Color(0xFFE84A7A)),
          (AttachmentPanelAction.gallery, Icons.photo_library_rounded, 'Gallery', const Color(0xFF8B5CF6)),
          (AttachmentPanelAction.video, Icons.videocam_rounded, 'Video', const Color(0xFFEF4444)),
          (AttachmentPanelAction.document, Icons.insert_drive_file_rounded, 'Document', const Color(0xFF3B82F6)),
          (AttachmentPanelAction.audio, Icons.audiotrack_rounded, 'Audio', const Color(0xFFF59E0B)),
          (AttachmentPanelAction.location, Icons.location_on_rounded, 'Location', const Color(0xFF10B981)),
          (AttachmentPanelAction.liveLocation, Icons.my_location_rounded, 'Live', const Color(0xFF14B8A6)),
          (AttachmentPanelAction.contact, Icons.person_rounded, 'Contact', const Color(0xFF06B6D4)),
          (AttachmentPanelAction.gif, Icons.gif_box_rounded, 'GIF', const Color(0xFFEC4899)),
          (AttachmentPanelAction.sticker, Icons.sticky_note_2_rounded, 'Sticker', const Color(0xFFF97316)),
          (AttachmentPanelAction.poll, Icons.poll_rounded, 'Poll', const Color(0xFF6366F1)),
          (AttachmentPanelAction.qr, Icons.qr_code_2_rounded, 'QR', const Color(0xFF64748B)),
        ];

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Material(
              color: scheme.surface,
              elevation: 8,
              borderRadius: BorderRadius.circular(24),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: scheme.outline.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Share',
                        style: Theme.of(ctx).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(height: 16),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: items.length,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        mainAxisSpacing: 14,
                        crossAxisSpacing: 10,
                        childAspectRatio: 0.82,
                      ),
                      itemBuilder: (context, i) {
                        final (action, icon, label, color) = items[i];
                        return TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0.85, end: 1),
                          duration: Duration(milliseconds: 180 + i * 30),
                          curve: Curves.easeOutBack,
                          builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () {
                              Navigator.pop(ctx);
                              onAction(action);
                            },
                            child: Column(
                              children: [
                                CircleAvatar(
                                  radius: 28,
                                  backgroundColor: color.withValues(alpha: 0.14),
                                  child: Icon(icon, color: color, size: 26),
                                ),
                                const SizedBox(height: 8),
                                Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

IconData iconForKind(AttachmentKind kind) {
  switch (kind) {
    case AttachmentKind.image:
      return Icons.image_rounded;
    case AttachmentKind.video:
      return Icons.videocam_rounded;
    case AttachmentKind.audio:
      return Icons.audiotrack_rounded;
    case AttachmentKind.voice:
      return Icons.mic_rounded;
    case AttachmentKind.pdf:
      return Icons.picture_as_pdf_rounded;
    case AttachmentKind.zip:
      return Icons.folder_zip_rounded;
    case AttachmentKind.apk:
      return Icons.android_rounded;
    case AttachmentKind.gif:
      return Icons.gif_box_rounded;
    case AttachmentKind.sticker:
      return Icons.sticky_note_2_rounded;
    case AttachmentKind.location:
    case AttachmentKind.liveLocation:
      return Icons.location_on_rounded;
    case AttachmentKind.contact:
      return Icons.person_rounded;
    case AttachmentKind.poll:
      return Icons.poll_rounded;
    case AttachmentKind.qr:
      return Icons.qr_code_2_rounded;
    case AttachmentKind.document:
    case AttachmentKind.unknown:
      return Icons.insert_drive_file_rounded;
  }
}
