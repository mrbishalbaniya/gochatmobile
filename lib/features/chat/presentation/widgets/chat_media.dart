import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../domain/media_url.dart';
import '../../media/media_cache.dart';

class ChatCachedImage extends StatelessWidget {
  const ChatCachedImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.borderRadius,
    this.heroTag,
  });

  final String url;
  final BoxFit fit;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final Object? heroTag;

  @override
  Widget build(BuildContext context) {
    final resolved = mediaAbsoluteUrl(url);
    final isLocal = url.startsWith('/') || url.contains(':\\') || url.startsWith('file:');

    Widget child;
    if (isLocal) {
      final path = url.startsWith('file:') ? Uri.parse(url).toFilePath() : url;
      child = Image.file(
        File(path),
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => ColoredBox(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: Icon(Icons.broken_image_outlined, color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      );
    } else {
      child = CachedNetworkImage(
        imageUrl: resolved,
        cacheManager: ChatMediaCache.instance,
        width: width,
        height: height,
        fit: fit,
        memCacheWidth: 1200,
        fadeInDuration: const Duration(milliseconds: 180),
        placeholder: (context, _) => ColoredBox(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: const Center(
            child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)),
          ),
        ),
        errorWidget: (context, url, error) => ColoredBox(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: Icon(Icons.broken_image_outlined, color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      );
    }

    if (borderRadius != null) {
      child = ClipRRect(borderRadius: borderRadius!, child: child);
    }
    if (heroTag != null) {
      child = Hero(tag: heroTag!, child: child);
    }
    return child;
  }
}

Future<void> openImageGallery(
  BuildContext context, {
  required List<String> urls,
  int initialIndex = 0,
}) {
  return Navigator.of(context).push(
    PageRouteBuilder(
      opaque: false,
      barrierColor: Colors.black87,
      pageBuilder: (context, animation, secondaryAnimation) =>
          _ImageGalleryPage(urls: urls, initialIndex: initialIndex),
      transitionsBuilder: (context, animation, secondaryAnimation, child) =>
          FadeTransition(opacity: animation, child: child),
    ),
  );
}

class _ImageGalleryPage extends StatefulWidget {
  const _ImageGalleryPage({required this.urls, required this.initialIndex});

  final List<String> urls;
  final int initialIndex;

  @override
  State<_ImageGalleryPage> createState() => _ImageGalleryPageState();
}

class _ImageGalleryPageState extends State<_ImageGalleryPage> {
  late final PageController _page;
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex.clamp(0, widget.urls.length - 1);
    _page = PageController(initialPage: _index);
  }

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  String get _current => mediaAbsoluteUrl(widget.urls[_index]);

  Future<void> _share() async {
    await SharePlus.instance.share(ShareParams(text: _current));
  }

  Future<void> _openExternal() async {
    final uri = Uri.tryParse(_current);
    if (uri != null) await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text('${_index + 1} / ${widget.urls.length}'),
        actions: [
          IconButton(tooltip: 'Share', onPressed: _share, icon: const Icon(Icons.share_rounded)),
          IconButton(tooltip: 'Open', onPressed: _openExternal, icon: const Icon(Icons.open_in_new_rounded)),
        ],
      ),
      body: PageView.builder(
        controller: _page,
        itemCount: widget.urls.length,
        onPageChanged: (i) => setState(() => _index = i),
        itemBuilder: (context, i) {
          final raw = widget.urls[i];
          final url = mediaAbsoluteUrl(raw);
          final isLocal = raw.startsWith('/') || raw.contains(':\\') || raw.startsWith('file:');
          return InteractiveViewer(
            minScale: 1,
            maxScale: 5,
            child: Center(
              child: Hero(
                tag: 'gallery-$url-$i',
                child: isLocal
                    ? Image.file(File(raw.startsWith('file:') ? Uri.parse(raw).toFilePath() : raw), fit: BoxFit.contain)
                    : CachedNetworkImage(
                        imageUrl: url,
                        cacheManager: ChatMediaCache.instance,
                        fit: BoxFit.contain,
                        memCacheWidth: 2000,
                      ),
              ),
            ),
          );
        },
      ),
    );
  }
}
