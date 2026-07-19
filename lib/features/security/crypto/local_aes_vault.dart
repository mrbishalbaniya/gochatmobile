import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import '../data/secure_vault.dart';

/// Encrypts local payloads (drafts, prefs blobs) with a device-bound AES-GCM key.
class LocalAesVault {
  LocalAesVault(this._vault);

  final SecureVault _vault;
  static const _masterKey = 'pulse_vault_master_v1';
  final _algo = AesGcm.with256bits();
  SecretKey? _cached;

  Future<SecretKey> _master() async {
    if (_cached != null) return _cached!;
    final existing = await _vault.read(_masterKey);
    if (existing != null && existing.isNotEmpty) {
      final bytes = base64Decode(existing);
      _cached = SecretKey(bytes);
      return _cached!;
    }
    final key = await _algo.newSecretKey();
    final bytes = await key.extractBytes();
    await _vault.write(_masterKey, base64Encode(bytes));
    _cached = key;
    return key;
  }

  Future<String> encryptString(String plaintext) async {
    final key = await _master();
    final box = await _algo.encrypt(
      utf8.encode(plaintext),
      secretKey: key,
    );
    final packed = <int>[
      ...box.nonce,
      ...box.cipherText,
      ...box.mac.bytes,
    ];
    return base64Encode(packed);
  }

  Future<String> decryptString(String ciphertext) async {
    final key = await _master();
    final packed = base64Decode(ciphertext);
    if (packed.length < 28) throw StateError('Invalid ciphertext');
    final nonce = packed.sublist(0, 12);
    final mac = packed.sublist(packed.length - 16);
    final cipherText = packed.sublist(12, packed.length - 16);
    final clear = await _algo.decrypt(
      SecretBox(cipherText, nonce: nonce, mac: Mac(mac)),
      secretKey: key,
    );
    return utf8.decode(clear);
  }

  Future<Uint8List> encryptBytes(Uint8List data) async {
    final key = await _master();
    final box = await _algo.encrypt(data, secretKey: key);
    return Uint8List.fromList([...box.nonce, ...box.cipherText, ...box.mac.bytes]);
  }

  Future<Uint8List> decryptBytes(Uint8List packed) async {
    final key = await _master();
    if (packed.length < 28) throw StateError('Invalid ciphertext');
    final nonce = packed.sublist(0, 12);
    final mac = packed.sublist(packed.length - 16);
    final cipherText = packed.sublist(12, packed.length - 16);
    final clear = await _algo.decrypt(
      SecretBox(cipherText, nonce: nonce, mac: Mac(mac)),
      secretKey: key,
    );
    return Uint8List.fromList(clear);
  }
}
