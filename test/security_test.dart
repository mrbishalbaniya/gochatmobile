import 'package:flutter_test/flutter_test.dart';
import 'package:pulse_chat/features/security/crypto/crypto_service.dart';
import 'package:pulse_chat/features/security/crypto/key_manager.dart';
import 'package:pulse_chat/features/security/domain/privacy_preferences.dart';

void main() {
  group('PassThroughCryptoService', () {
    const crypto = PassThroughCryptoService();

    test('reports honest non-E2EE status', () {
      expect(crypto.messagesAreE2ee, isFalse);
      expect(crypto.callsAreE2ee, isFalse);
      expect(crypto.messageSecurityLabel, contains('TLS'));
      expect(crypto.callSecurityLabel, contains('DTLS-SRTP'));
    });

    test('passthrough encrypt/decrypt round-trips', () async {
      final enc = await crypto.encryptMessage(conversationId: 'c1', plaintext: 'hello');
      expect(enc.isPlaintextPassthrough, isTrue);
      final clear = await crypto.decryptMessage(conversationId: 'c1', payload: enc);
      expect(clear, 'hello');
    });
  });

  group('PrivacyPreferences', () {
    test('json round-trip', () {
      final p = PrivacyPreferences(readReceiptsEnabled: false, lastSeenVisible: false);
      final again = PrivacyPreferences.fromJson(p.toJson());
      expect(again.readReceiptsEnabled, isFalse);
      expect(again.lastSeenVisible, isFalse);
      expect(again.typingIndicatorsEnabled, isTrue);
    });
  });

  group('KeyManager.safetyNumber', () {
    test('is order-independent', () {
      final a = KeyManager.safetyNumber('aaa', 'bbb');
      final b = KeyManager.safetyNumber('bbb', 'aaa');
      expect(a, b);
      expect(a.split(' ').length, 3);
    });
  });
}
