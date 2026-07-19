import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';

import '../../services/api_client.dart';
import 'offline_sync_queue.dart';

typedef SyncFlushHook = Future<void> Function();

/// Coordinates offline queue flush + conversation refresh on reconnect / resume.
class BackgroundSyncManager with WidgetsBindingObserver {
  BackgroundSyncManager({
    required this.api,
    required this.queue,
    this.onFlushMessages,
    this.onRefreshInbox,
  });

  final ApiClient api;
  final OfflineSyncQueue queue;
  final SyncFlushHook? onFlushMessages;
  final SyncFlushHook? onRefreshInbox;

  StreamSubscription? _connectivitySub;
  bool _flushing = false;
  bool _started = false;

  void start() {
    if (_started) return;
    _started = true;
    WidgetsBinding.instance.addObserver(this);
    _connectivitySub = Connectivity().onConnectivityChanged.listen((_) {
      flush();
    });
    flush();
  }

  void stop() {
    if (!_started) return;
    _started = false;
    WidgetsBinding.instance.removeObserver(this);
    _connectivitySub?.cancel();
    _connectivitySub = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      flush();
    }
  }

  Future<void> flush() async {
    if (_flushing) return;
    _flushing = true;
    try {
      await onFlushMessages?.call();
      await _flushExtraOps();
      await onRefreshInbox?.call();
    } catch (_) {
    } finally {
      _flushing = false;
    }
  }

  Future<void> _flushExtraOps() async {
    final ops = await queue.load();
    for (final op in List<SyncOp>.from(ops)) {
      if (op.type == SyncOpType.message) continue; // handled by ChatProvider.flushPending
      if (op.attempts > 8) {
        await queue.remove(op.id);
        continue;
      }
      try {
        switch (op.type) {
          case SyncOpType.reaction:
            final messageId = op.payload['messageId'] as String?;
            final emoji = op.payload['emoji'] as String?;
            if (messageId != null && emoji != null) {
              await api.reactMessage(messageId, emoji);
            }
          case SyncOpType.edit:
            final messageId = op.payload['messageId'] as String?;
            final body = op.payload['body'] as String?;
            if (messageId != null && body != null) {
              await api.editMessage(messageId, body);
            }
          case SyncOpType.delete:
            final messageId = op.payload['messageId'] as String?;
            if (messageId != null) {
              await api.deleteMessage(messageId, forEveryone: op.payload['forEveryone'] == true);
            }
          case SyncOpType.receipt:
            final ids = (op.payload['messageIds'] as List?)?.map((e) => '$e').toList() ?? const [];
            final status = (op.payload['status'] as String?) ?? 'read';
            if (ids.isNotEmpty) {
              if (status == 'delivered') {
                await api.markDelivered(op.conversationId, ids);
              } else {
                await api.markRead(op.conversationId, ids);
              }
            }
          case SyncOpType.message:
            break;
        }
        await queue.remove(op.id);
      } catch (_) {
        await queue.bumpAttempt(op.id);
        break;
      }
    }
  }
}
