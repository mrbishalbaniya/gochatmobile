import '../../../config/env.dart';

/// Resolve relative `/uploads/...` URLs against the API host.
String mediaAbsoluteUrl(String? url) {
  if (url == null || url.isEmpty) return '';
  if (url.startsWith('http://') || url.startsWith('https://')) return url;
  final api = Uri.parse(Env.apiBaseUrl);
  final origin = '${api.scheme}://${api.host}${api.hasPort ? ':${api.port}' : ''}';
  if (url.startsWith('/')) return '$origin$url';
  return '$origin/$url';
}

String guessMessageTypeFromMime(String? mime, {String? fileName}) {
  final m = (mime ?? '').toLowerCase();
  final n = (fileName ?? '').toLowerCase();
  if (m.startsWith('image/') || n.endsWith('.gif')) {
    if (m.contains('gif') || n.endsWith('.gif')) return 'gif';
    return 'image';
  }
  if (m.startsWith('video/')) return 'video';
  if (m.startsWith('audio/')) return 'audio';
  if (m.contains('pdf') || n.endsWith('.pdf')) return 'pdf';
  if (n.endsWith('.zip')) return 'zip';
  return 'document';
}
