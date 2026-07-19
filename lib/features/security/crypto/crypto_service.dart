/// Application-layer crypto facade — ready for Signal Protocol / MLS swap-in.
///
/// Today messages remain transport-encrypted (TLS/WSS) until the backend
/// publishes prekeys. Callers must use [messagesAreE2ee] / [callsAreE2ee]
/// for honest UX instead of hardcoding "end-to-end encrypted".
abstract class CryptoService {
  bool get messagesAreE2ee;
  bool get mediaAreE2ee;
  bool get callsAreE2ee;
  bool get groupAreE2ee;

  String get messageSecurityLabel;
  String get callSecurityLabel;

  /// Encrypt outbound message body for a conversation (pass-through until E2EE).
  Future<EncryptedPayload> encryptMessage({
    required String conversationId,
    required String plaintext,
  });

  Future<String> decryptMessage({
    required String conversationId,
    required EncryptedPayload payload,
  });

  Future<EncryptedPayload> encryptBytes({
    required String conversationId,
    required List<int> bytes,
    String contentType = 'application/octet-stream',
  });

  Future<List<int>> decryptBytes({
    required String conversationId,
    required EncryptedPayload payload,
  });
}

class EncryptedPayload {
  EncryptedPayload({
    required this.ciphertext,
    required this.nonce,
    this.version = 1,
    this.algorithm = 'none',
    this.metadata = const {},
  });

  final List<int> ciphertext;
  final List<int> nonce;
  final int version;
  final String algorithm;
  final Map<String, dynamic> metadata;

  bool get isPlaintextPassthrough => algorithm == 'none' || algorithm == 'passthrough';

  Map<String, dynamic> toJson() => {
        'v': version,
        'alg': algorithm,
        'n': nonce,
        'c': ciphertext,
        'meta': metadata,
      };

  factory EncryptedPayload.fromJson(Map<String, dynamic> j) => EncryptedPayload(
        version: (j['v'] as num?)?.toInt() ?? 1,
        algorithm: (j['alg'] as String?) ?? 'none',
        nonce: ((j['n'] as List?) ?? const []).map((e) => (e as num).toInt()).toList(),
        ciphertext: ((j['c'] as List?) ?? const []).map((e) => (e as num).toInt()).toList(),
        metadata: Map<String, dynamic>.from(j['meta'] as Map? ?? {}),
      );

  factory EncryptedPayload.passthrough(List<int> plaintext) => EncryptedPayload(
        ciphertext: plaintext,
        nonce: const [],
        algorithm: 'passthrough',
      );
}

/// Current production behavior: TLS/WSS + WebRTC DTLS-SRTP only.
class PassThroughCryptoService implements CryptoService {
  const PassThroughCryptoService();

  @override
  bool get messagesAreE2ee => false;

  @override
  bool get mediaAreE2ee => false;

  @override
  bool get callsAreE2ee => false;

  @override
  bool get groupAreE2ee => false;

  @override
  String get messageSecurityLabel => 'Protected in transit (TLS)';

  @override
  String get callSecurityLabel => 'Protected with DTLS-SRTP';

  @override
  Future<EncryptedPayload> encryptMessage({
    required String conversationId,
    required String plaintext,
  }) async =>
      EncryptedPayload.passthrough(plaintext.codeUnits);

  @override
  Future<String> decryptMessage({
    required String conversationId,
    required EncryptedPayload payload,
  }) async =>
      String.fromCharCodes(payload.ciphertext);

  @override
  Future<EncryptedPayload> encryptBytes({
    required String conversationId,
    required List<int> bytes,
    String contentType = 'application/octet-stream',
  }) async =>
      EncryptedPayload.passthrough(bytes);

  @override
  Future<List<int>> decryptBytes({
    required String conversationId,
    required EncryptedPayload payload,
  }) async =>
      payload.ciphertext;
}
