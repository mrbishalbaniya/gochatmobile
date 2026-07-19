import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import 'attachment_kind.dart';
import 'media_upload_item.dart';

/// Centralized pickers — keeps screens free of platform details.
class MediaPickerService {
  MediaPickerService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  Future<List<ComposeAttachment>> pickGalleryImages({int quality = 85}) async {
    final files = await _picker.pickMultiImage(imageQuality: quality, maxWidth: 1920);
    return [
      for (final x in files) ComposeAttachment.fromFile(File(x.path), mimeType: 'image/jpeg'),
    ];
  }

  Future<ComposeAttachment?> takePhoto({int quality = 85}) async {
    final cam = await Permission.camera.request();
    if (!cam.isGranted) return null;
    final x = await _picker.pickImage(source: ImageSource.camera, imageQuality: quality, maxWidth: 1920);
    if (x == null) return null;
    return ComposeAttachment.fromFile(File(x.path), mimeType: 'image/jpeg');
  }

  Future<ComposeAttachment?> takeVideo() async {
    final cam = await Permission.camera.request();
    if (!cam.isGranted) return null;
    final x = await _picker.pickVideo(source: ImageSource.camera, maxDuration: const Duration(minutes: 3));
    if (x == null) return null;
    return ComposeAttachment.fromFile(File(x.path), mimeType: 'video/mp4');
  }

  Future<List<ComposeAttachment>> pickGalleryVideos() async {
    // image_picker multi-video is limited; pick one high-quality video for now.
    final x = await _picker.pickVideo(source: ImageSource.gallery, maxDuration: const Duration(minutes: 10));
    if (x == null) return const [];
    return [ComposeAttachment.fromFile(File(x.path), mimeType: 'video/mp4')];
  }

  Future<List<ComposeAttachment>> pickDocuments() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: const [
        'pdf', 'doc', 'docx', 'xls', 'xlsx', 'ppt', 'pptx', 'zip', 'rar', 'apk', 'txt', 'csv',
      ],
    );
    if (result == null) return const [];
    final out = <ComposeAttachment>[];
    for (final f in result.files) {
      if (f.path == null) continue;
      final mime = _mimeForExt(f.extension);
      out.add(ComposeAttachment.fromFile(File(f.path!), mimeType: mime));
    }
    return out;
  }

  Future<List<ComposeAttachment>> pickAudio() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: const ['mp3', 'm4a', 'aac', 'wav', 'ogg'],
    );
    if (result == null) return const [];
    return [
      for (final f in result.files)
        if (f.path != null) ComposeAttachment.fromFile(File(f.path!), mimeType: 'audio/mpeg'),
    ];
  }

  Future<List<ComposeAttachment>> pickGifs() async {
    final files = await _picker.pickMultiImage(imageQuality: 100);
    return [
      for (final x in files)
        ComposeAttachment.fromFile(
          File(x.path),
          mimeType: x.path.toLowerCase().endsWith('.gif') ? 'image/gif' : 'image/jpeg',
        ),
    ];
  }

  String? validateAll(List<ComposeAttachment> items) {
    if (items.length > MediaLimits.maxBatch) {
      return 'Too many files (max ${MediaLimits.maxBatch})';
    }
    for (final item in items) {
      final err = MediaValidation.validateFile(item.file, mime: item.mimeType);
      if (err != null) return '${item.fileName}: $err';
    }
    return null;
  }

  String _mimeForExt(String? ext) {
    switch ((ext ?? '').toLowerCase()) {
      case 'pdf':
        return 'application/pdf';
      case 'zip':
        return 'application/zip';
      case 'apk':
        return 'application/vnd.android.package-archive';
      case 'doc':
      case 'docx':
        return 'application/msword';
      case 'xls':
      case 'xlsx':
        return 'application/vnd.ms-excel';
      case 'ppt':
      case 'pptx':
        return 'application/vnd.ms-powerpoint';
      default:
        return 'application/octet-stream';
    }
  }

  @visibleForTesting
  ImagePicker get picker => _picker;
}
