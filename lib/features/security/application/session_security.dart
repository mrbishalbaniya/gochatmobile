import 'package:flutter/services.dart';

import '../../../features/chat/media/media_cache.dart';
import '../../../features/notifications/offline_sync_queue.dart';
import '../../../services/token_store.dart';
import '../crypto/key_manager.dart';
import '../data/secure_vault.dart';
import '../domain/security_event.dart';

/// Clears local secrets, caches, and queues on logout / compromise response.
class SessionSecurity {
  SessionSecurity({
    required this.tokens,
    required this.vault,
    required this.syncQueue,
    this.audit,
    this.keyManager,
  });

  final TokenStore tokens;
  final SecureVault vault;
  final OfflineSyncQueue syncQueue;
  final SecurityAuditLog? audit;
  final KeyManager? keyManager;

  Future<void> wipeLocal({bool wipeIdentityKeys = false}) async {
    await Clipboard.setData(const ClipboardData(text: ''));
    await tokens.clear();
    await syncQueue.save(const []);
    await ChatMediaCache.clear();

    // Clear transient + privacy local copies; keep identity keys unless requested.
    await vault.deleteAll(const [
      'pulse_offline_sync_v1',
      'pulse_pending_notif_reply',
      'pulse_device_token_v1',
    ]);

    if (wipeIdentityKeys) {
      await vault.wipePulseKeys();
    }

    await audit?.record(SecurityEventType.wipe, detail: wipeIdentityKeys ? 'full' : 'session');
  }

  Future<void> onLogout() => wipeLocal(wipeIdentityKeys: false);

  Future<void> ensureCryptoReady() async {
    final km = keyManager;
    if (km == null) return;
    await km.ensureIdentityKeys();
    await km.ensureSignedPreKey();
  }
}
