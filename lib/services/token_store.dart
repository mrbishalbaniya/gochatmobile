import '../features/security/data/secure_vault.dart';

class TokenStore {
  TokenStore({SecureVault? vault}) : _vault = vault ?? SecureVault();

  final SecureVault _vault;
  static const _access = 'pulse_access';
  static const _refresh = 'pulse_refresh';

  Future<String?> getAccess() => _vault.read(_access);
  Future<String?> getRefresh() => _vault.read(_refresh);

  Future<void> setTokens(String access, String refresh) async {
    await _vault.write(_access, access);
    await _vault.write(_refresh, refresh);
  }

  Future<void> clear() async {
    await _vault.delete(_access);
    await _vault.delete(_refresh);
  }
}
