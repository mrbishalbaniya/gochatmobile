import 'dart:io';

import 'package:path/path.dart' as p;

/// Extensible attachment taxonomy — map to backend message `type` strings.
enum AttachmentKind {
  image,
  video,
  audio,
  voice,
  document,
  pdf,
  zip,
  apk,
  gif,
  sticker,
  location,
  liveLocation,
  contact,
  poll,
  qr,
  unknown,
}

extension AttachmentKindX on AttachmentKind {
  String get messageType {
    switch (this) {
      case AttachmentKind.image:
        return 'image';
      case AttachmentKind.video:
        return 'video';
      case AttachmentKind.audio:
        return 'audio';
      case AttachmentKind.voice:
        return 'voice';
      case AttachmentKind.document:
        return 'document';
      case AttachmentKind.pdf:
        return 'pdf';
      case AttachmentKind.zip:
        return 'zip';
      case AttachmentKind.apk:
        return 'apk';
      case AttachmentKind.gif:
        return 'gif';
      case AttachmentKind.sticker:
        return 'sticker';
      case AttachmentKind.location:
      case AttachmentKind.liveLocation:
        return 'location';
      case AttachmentKind.contact:
        return 'contact';
      case AttachmentKind.poll:
        return 'poll';
      case AttachmentKind.qr:
        return 'text';
      case AttachmentKind.unknown:
        return 'document';
    }
  }

  String get label {
    switch (this) {
      case AttachmentKind.image:
        return 'Photo';
      case AttachmentKind.video:
        return 'Video';
      case AttachmentKind.audio:
        return 'Audio';
      case AttachmentKind.voice:
        return 'Voice';
      case AttachmentKind.document:
        return 'Document';
      case AttachmentKind.pdf:
        return 'PDF';
      case AttachmentKind.zip:
        return 'ZIP';
      case AttachmentKind.apk:
        return 'APK';
      case AttachmentKind.gif:
        return 'GIF';
      case AttachmentKind.sticker:
        return 'Sticker';
      case AttachmentKind.location:
        return 'Location';
      case AttachmentKind.liveLocation:
        return 'Live location';
      case AttachmentKind.contact:
        return 'Contact';
      case AttachmentKind.poll:
        return 'Poll';
      case AttachmentKind.qr:
        return 'QR';
      case AttachmentKind.unknown:
        return 'File';
    }
  }

  IconDataSpec get icon {
    switch (this) {
      case AttachmentKind.image:
        return const IconDataSpec(0xe3f4); // image
      case AttachmentKind.video:
        return const IconDataSpec(0xe04b);
      case AttachmentKind.audio:
        return const IconDataSpec(0xe3a1);
      case AttachmentKind.voice:
        return const IconDataSpec(0xe029);
      case AttachmentKind.document:
        return const IconDataSpec(0xe873);
      case AttachmentKind.pdf:
        return const IconDataSpec(0xe415);
      case AttachmentKind.zip:
        return const IconDataSpec(0xef73);
      case AttachmentKind.apk:
        return const IconDataSpec(0xe859);
      case AttachmentKind.gif:
        return const IconDataSpec(0xe908);
      case AttachmentKind.sticker:
        return const IconDataSpec(0xe91a);
      case AttachmentKind.location:
      case AttachmentKind.liveLocation:
        return const IconDataSpec(0xe55f);
      case AttachmentKind.contact:
        return const IconDataSpec(0xe7fd);
      case AttachmentKind.poll:
        return const IconDataSpec(0xe94a);
      case AttachmentKind.qr:
        return const IconDataSpec(0xe3d3);
      case AttachmentKind.unknown:
        return const IconDataSpec(0xe24d);
    }
  }
}

/// Avoid importing Material in domain — use code points.
class IconDataSpec {
  const IconDataSpec(this.codePoint);
  final int codePoint;
}

AttachmentKind kindFromMime(String? mime, {String? fileName}) {
  final m = (mime ?? '').toLowerCase();
  final n = (fileName ?? '').toLowerCase();
  if (m.contains('gif') || n.endsWith('.gif')) return AttachmentKind.gif;
  if (m.startsWith('image/')) return AttachmentKind.image;
  if (m.startsWith('video/')) return AttachmentKind.video;
  if (m.startsWith('audio/')) return AttachmentKind.audio;
  if (m.contains('pdf') || n.endsWith('.pdf')) return AttachmentKind.pdf;
  if (n.endsWith('.zip') || n.endsWith('.rar')) return AttachmentKind.zip;
  if (n.endsWith('.apk')) return AttachmentKind.apk;
  if (n.endsWith('.doc') || n.endsWith('.docx') || n.endsWith('.xls') || n.endsWith('.xlsx') || n.endsWith('.ppt') || n.endsWith('.pptx')) {
    return AttachmentKind.document;
  }
  return AttachmentKind.document;
}

class MediaLimits {
  static const maxImageBytes = 25 * 1024 * 1024;
  static const maxVideoBytes = 100 * 1024 * 1024;
  static const maxDocBytes = 50 * 1024 * 1024;
  static const maxAudioBytes = 25 * 1024 * 1024;
  static const maxBatch = 12;

  static int maxFor(AttachmentKind kind) {
    switch (kind) {
      case AttachmentKind.video:
        return maxVideoBytes;
      case AttachmentKind.audio:
      case AttachmentKind.voice:
        return maxAudioBytes;
      case AttachmentKind.image:
      case AttachmentKind.gif:
      case AttachmentKind.sticker:
        return maxImageBytes;
      default:
        return maxDocBytes;
    }
  }
}

class MediaValidation {
  static String? validateFile(File file, {String? mime}) {
    if (!file.existsSync()) return 'File not found';
    final name = p.basename(file.path);
    final kind = kindFromMime(mime, fileName: name);
    final size = file.lengthSync();
    if (size <= 0) return 'Empty or corrupted file';
    final max = MediaLimits.maxFor(kind);
    if (size > max) {
      final mb = (max / (1024 * 1024)).round();
      return 'File too large (max ${mb}MB)';
    }
    return null;
  }

  static String formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
