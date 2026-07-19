import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';

import '../security/data/secure_vault.dart';

enum SyncOpType {
  message,
  reaction,
  edit,
  delete,
  receipt,
}

/// Unified offline outbound sync queue (messages, reactions, edits, deletes).
class OfflineSyncQueue {
  OfflineSyncQueue({FlutterSecureStorage? storage})
      : _storage = storage ?? SecureVault.defaultStorage;

  static const _key = 'pulse_offline_sync_v1';
  final FlutterSecureStorage _storage;
  final _uuid = const Uuid();

  Future<List<SyncOp>> load() async {
    final raw = await _storage.read(key: _key);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List;
      return list.map((e) => SyncOp.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> save(List<SyncOp> items) async {
    await _storage.write(key: _key, value: jsonEncode(items.map((e) => e.toJson()).toList()));
  }

  Future<SyncOp> enqueue({
    required SyncOpType type,
    required String conversationId,
    required Map<String, dynamic> payload,
    String? clientId,
  }) async {
    final op = SyncOp(
      id: clientId ?? _uuid.v4(),
      type: type,
      conversationId: conversationId,
      payload: payload,
      createdAt: DateTime.now().toUtc().toIso8601String(),
      attempts: 0,
    );
    final all = await load();
    all.add(op);
    await save(all);
    return op;
  }

  Future<void> remove(String id) async {
    final all = await load();
    all.removeWhere((e) => e.id == id);
    await save(all);
  }

  Future<void> bumpAttempt(String id) async {
    final all = await load();
    for (final e in all) {
      if (e.id == id) e.attempts += 1;
    }
    await save(all);
  }
}

class SyncOp {
  SyncOp({
    required this.id,
    required this.type,
    required this.conversationId,
    required this.payload,
    required this.createdAt,
    this.attempts = 0,
  });

  final String id;
  final SyncOpType type;
  final String conversationId;
  final Map<String, dynamic> payload;
  final String createdAt;
  int attempts;

  factory SyncOp.fromJson(Map<String, dynamic> j) => SyncOp(
        id: j['id'] as String,
        type: SyncOpType.values.firstWhere(
          (e) => e.name == j['type'],
          orElse: () => SyncOpType.message,
        ),
        conversationId: j['conversationId'] as String,
        payload: Map<String, dynamic>.from(j['payload'] as Map? ?? {}),
        createdAt: j['createdAt'] as String? ?? '',
        attempts: (j['attempts'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'conversationId': conversationId,
        'payload': payload,
        'createdAt': createdAt,
        'attempts': attempts,
      };
}

/// Back-compat wrapper around the old text-only pending queue shape.
class PendingMessageQueue {
  PendingMessageQueue({OfflineSyncQueue? queue}) : _queue = queue ?? OfflineSyncQueue();

  final OfflineSyncQueue _queue;

  Future<List<PendingOutbound>> load() async {
    final ops = await _queue.load();
    return ops
        .where((o) => o.type == SyncOpType.message)
        .map(
          (o) => PendingOutbound(
            conversationId: o.conversationId,
            body: (o.payload['body'] as String?) ?? '',
            clientMessageId: o.id,
            replyToId: o.payload['replyToId'] as String?,
            createdAt: o.createdAt,
          ),
        )
        .toList();
  }

  Future<void> enqueue(PendingOutbound item) async {
    await _queue.enqueue(
      type: SyncOpType.message,
      conversationId: item.conversationId,
      clientId: item.clientMessageId,
      payload: {
        'body': item.body,
        'replyToId': item.replyToId,
      },
    );
  }

  Future<void> remove(String clientMessageId) => _queue.remove(clientMessageId);
}

class PendingOutbound {
  PendingOutbound({
    required this.conversationId,
    required this.body,
    required this.clientMessageId,
    this.replyToId,
    required this.createdAt,
  });

  final String conversationId;
  final String body;
  final String clientMessageId;
  final String? replyToId;
  final String createdAt;

  factory PendingOutbound.fromJson(Map<String, dynamic> j) => PendingOutbound(
        conversationId: j['conversationId'] as String,
        body: j['body'] as String,
        clientMessageId: j['clientMessageId'] as String,
        replyToId: j['replyToId'] as String?,
        createdAt: j['createdAt'] as String,
      );

  Map<String, dynamic> toJson() => {
        'conversationId': conversationId,
        'body': body,
        'clientMessageId': clientMessageId,
        'replyToId': replyToId,
        'createdAt': createdAt,
      };
}
