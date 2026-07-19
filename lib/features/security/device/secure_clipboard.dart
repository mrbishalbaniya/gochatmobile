import 'dart:async';

import 'package:flutter/services.dart';

/// Clipboard helper that clears sensitive text after a short TTL.
class SecureClipboard {
  SecureClipboard._();

  static Timer? _clearTimer;

  static Future<void> copy(String text, {Duration ttl = const Duration(seconds: 60)}) async {
    await Clipboard.setData(ClipboardData(text: text));
    _clearTimer?.cancel();
    _clearTimer = Timer(ttl, () async {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      if (data?.text == text) {
        await Clipboard.setData(const ClipboardData(text: ''));
      }
    });
  }
}
