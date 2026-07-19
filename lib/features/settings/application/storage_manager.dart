import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../chat/media/media_cache.dart';

class StorageBreakdown {
  StorageBreakdown({
    required this.cacheBytes,
    required this.tempBytes,
    required this.totalBytes,
  });

  final int cacheBytes;
  final int tempBytes;
  final int totalBytes;

  String get cacheLabel => StorageManager.formatBytes(cacheBytes);
  String get tempLabel => StorageManager.formatBytes(tempBytes);
  String get totalLabel => StorageManager.formatBytes(totalBytes);
}

class StorageManager {
  const StorageManager();

  Future<StorageBreakdown> measure() async {
    var cache = 0;
    var temp = 0;
    try {
      final cacheDir = await getTemporaryDirectory();
      temp = await _dirSize(cacheDir);
    } catch (_) {}
    try {
      // Approximate media cache via temp + known cache manager folder when available.
      final support = await getApplicationSupportDirectory();
      cache = await _dirSize(support);
    } catch (_) {}
    return StorageBreakdown(
      cacheBytes: cache,
      tempBytes: temp,
      totalBytes: cache + temp,
    );
  }

  Future<void> clearCache() async {
    await ChatMediaCache.clear();
    try {
      final tmp = await getTemporaryDirectory();
      await _clearDir(tmp);
    } catch (_) {}
  }

  Future<int> _dirSize(Directory dir) async {
    if (!await dir.exists()) return 0;
    var total = 0;
    await for (final entity in dir.list(recursive: true, followLinks: false)) {
      if (entity is File) {
        try {
          total += await entity.length();
        } catch (_) {}
      }
    }
    return total;
  }

  Future<void> _clearDir(Directory dir) async {
    if (!await dir.exists()) return;
    await for (final entity in dir.list(followLinks: false)) {
      try {
        await entity.delete(recursive: true);
      } catch (_) {}
    }
  }

  static String formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }
}
