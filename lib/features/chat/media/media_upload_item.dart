import 'dart:io';

import 'package:uuid/uuid.dart';

import 'attachment_kind.dart';

enum MediaUploadStatus { queued, uploading, paused, completed, failed, cancelled }

/// Single outbound media job in the upload queue.
class MediaUploadItem {
  MediaUploadItem({
    required this.id,
    required this.file,
    required this.kind,
    required this.fileName,
    this.mimeType,
    this.caption,
    this.durationMs,
    this.waveform,
    this.status = MediaUploadStatus.queued,
    this.progress = 0,
    this.error,
    this.localPreviewPath,
  });

  final String id;
  final File file;
  final AttachmentKind kind;
  final String fileName;
  final String? mimeType;
  String? caption;
  final int? durationMs;
  final String? waveform;
  MediaUploadStatus status;
  double progress;
  String? error;
  final String? localPreviewPath;

  int get bytes => file.existsSync() ? file.lengthSync() : 0;

  MediaUploadItem copy() => MediaUploadItem(
        id: id,
        file: file,
        kind: kind,
        fileName: fileName,
        mimeType: mimeType,
        caption: caption,
        durationMs: durationMs,
        waveform: waveform,
        status: status,
        progress: progress,
        error: error,
        localPreviewPath: localPreviewPath,
      );

  static MediaUploadItem fromFile(
    File file, {
    String? mimeType,
    String? caption,
    int? durationMs,
    String? waveform,
  }) {
    final name = file.uri.pathSegments.isNotEmpty ? file.uri.pathSegments.last : file.path;
    final kind = kindFromMime(mimeType, fileName: name);
    return MediaUploadItem(
      id: const Uuid().v4(),
      file: file,
      kind: kind,
      fileName: name,
      mimeType: mimeType,
      caption: caption,
      durationMs: durationMs,
      waveform: waveform,
      localPreviewPath: kind == AttachmentKind.image || kind == AttachmentKind.gif || kind == AttachmentKind.video
          ? file.path
          : null,
    );
  }
}

/// Pending compose attachments before the user hits send.
class ComposeAttachment {
  ComposeAttachment({
    required this.id,
    required this.file,
    required this.kind,
    required this.fileName,
    this.mimeType,
    this.caption = '',
  });

  final String id;
  final File file;
  final AttachmentKind kind;
  final String fileName;
  final String? mimeType;
  String caption;

  static ComposeAttachment fromFile(File file, {String? mimeType}) {
    final name = file.uri.pathSegments.isNotEmpty ? file.uri.pathSegments.last : file.path;
    return ComposeAttachment(
      id: const Uuid().v4(),
      file: file,
      kind: kindFromMime(mimeType, fileName: name),
      fileName: name,
      mimeType: mimeType,
    );
  }
}
