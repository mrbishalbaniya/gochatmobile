import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// Disk + memory cache policy for chat media thumbnails and full images.
/// Built on [cached_network_image]'s default manager with tighter retention.
class ChatMediaCache {
  ChatMediaCache._();

  static const key = 'pulse_chat_media_v1';

  static final CacheManager instance = CacheManager(
    Config(
      key,
      stalePeriod: const Duration(days: 14),
      maxNrOfCacheObjects: 800,
    ),
  );

  static Future<void> clear() => instance.emptyCache();
}
