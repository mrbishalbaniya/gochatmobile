import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import '../data/secure_vault.dart';

/// Signal-style key material scaffolding (identity + signed prekey).
///
/// Does not implement the full X3DH/Double Ratchet yet — stores device keys
/// securely so a future Signal Protocol / MLS backend can plug in without
/// redesigning the app layer.
class KeyManager {
  KeyManager(this._vault);

  final SecureVault _vault;
  static const _identityKey = 'pulse_identity_key_v1';
  static const _signedPreKey = 'pulse_signed_prekey_v1';
  static const _oneTimePrefix = 'pulse_otpk_';

  final _algo = X25519();
  final _random = Random.secure();

  Future<IdentityKeyPair> ensureIdentityKeys() async {
    final raw = await _vault.read(_identityKey);
    if (raw != null && raw.isNotEmpty) {
      return IdentityKeyPair.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    }
    final pair = await _algo.newKeyPair();
    final pub = await pair.extractPublicKey();
    final priv = await pair.extractPrivateKeyBytes();
    final id = IdentityKeyPair(
      publicKey: base64Encode(pub.bytes),
      privateKey: base64Encode(priv),
      createdAt: DateTime.now().toUtc().toIso8601String(),
    );
    await _vault.write(_identityKey, jsonEncode(id.toJson()));
    return id;
  }

  Future<SignedPreKey> ensureSignedPreKey() async {
    final raw = await _vault.read(_signedPreKey);
    if (raw != null && raw.isNotEmpty) {
      return SignedPreKey.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    }
    final pair = await _algo.newKeyPair();
    final pub = await pair.extractPublicKey();
    final priv = await pair.extractPrivateKeyBytes();
    final spk = SignedPreKey(
      id: _random.nextInt(1 << 24),
      publicKey: base64Encode(pub.bytes),
      privateKey: base64Encode(priv),
      createdAt: DateTime.now().toUtc().toIso8601String(),
    );
    await _vault.write(_signedPreKey, jsonEncode(spk.toJson()));
    return spk;
  }

  Future<List<OneTimePreKey>> generateOneTimePreKeys(int count) async {
    final out = <OneTimePreKey>[];
    for (var i = 0; i < count; i++) {
      final pair = await _algo.newKeyPair();
      final pub = await pair.extractPublicKey();
      final priv = await pair.extractPrivateKeyBytes();
      final id = _random.nextInt(1 << 24);
      final otpk = OneTimePreKey(
        id: id,
        publicKey: base64Encode(pub.bytes),
        privateKey: base64Encode(priv),
      );
      await _vault.write('$_oneTimePrefix$id', jsonEncode(otpk.toJson()));
      out.add(otpk);
    }
    return out;
  }

  /// Safety-number style fingerprint from two identity public keys.
  static String safetyNumber(String localPublicKey, String remotePublicKey) {
    final a = localPublicKey.compareTo(remotePublicKey) <= 0 ? localPublicKey : remotePublicKey;
    final b = localPublicKey.compareTo(remotePublicKey) <= 0 ? remotePublicKey : localPublicKey;
    final bytes = utf8.encode('$a|$b');
    // Simple stable numeric groups — replace with SHA-512 QR when E2EE ships.
    final digest = bytes.fold<int>(0, (p, e) => (p * 31 + e) & 0x7fffffff);
    final n = digest.toString().padLeft(12, '0');
    return '${n.substring(0, 4)} ${n.substring(4, 8)} ${n.substring(8, 12)}';
  }

  Future<Uint8List> exportPublicBundle() async {
    final id = await ensureIdentityKeys();
    final spk = await ensureSignedPreKey();
    final otpks = await generateOneTimePreKeys(5);
    final bundle = {
      'identityKey': id.publicKey,
      'signedPreKey': {'id': spk.id, 'publicKey': spk.publicKey},
      'oneTimePreKeys': otpks.map((e) => {'id': e.id, 'publicKey': e.publicKey}).toList(),
    };
    return Uint8List.fromList(utf8.encode(jsonEncode(bundle)));
  }
}

class IdentityKeyPair {
  IdentityKeyPair({
    required this.publicKey,
    required this.privateKey,
    required this.createdAt,
  });

  final String publicKey;
  final String privateKey;
  final String createdAt;

  Map<String, dynamic> toJson() => {
        'publicKey': publicKey,
        'privateKey': privateKey,
        'createdAt': createdAt,
      };

  factory IdentityKeyPair.fromJson(Map<String, dynamic> j) => IdentityKeyPair(
        publicKey: j['publicKey'] as String,
        privateKey: j['privateKey'] as String,
        createdAt: j['createdAt'] as String? ?? '',
      );
}

class SignedPreKey {
  SignedPreKey({
    required this.id,
    required this.publicKey,
    required this.privateKey,
    required this.createdAt,
  });

  final int id;
  final String publicKey;
  final String privateKey;
  final String createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'publicKey': publicKey,
        'privateKey': privateKey,
        'createdAt': createdAt,
      };

  factory SignedPreKey.fromJson(Map<String, dynamic> j) => SignedPreKey(
        id: (j['id'] as num).toInt(),
        publicKey: j['publicKey'] as String,
        privateKey: j['privateKey'] as String,
        createdAt: j['createdAt'] as String? ?? '',
      );
}

class OneTimePreKey {
  OneTimePreKey({
    required this.id,
    required this.publicKey,
    required this.privateKey,
  });

  final int id;
  final String publicKey;
  final String privateKey;

  Map<String, dynamic> toJson() => {
        'id': id,
        'publicKey': publicKey,
        'privateKey': privateKey,
      };

  factory OneTimePreKey.fromJson(Map<String, dynamic> j) => OneTimePreKey(
        id: (j['id'] as num).toInt(),
        publicKey: j['publicKey'] as String,
        privateKey: j['privateKey'] as String,
      );
}
