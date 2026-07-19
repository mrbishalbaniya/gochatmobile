import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:local_auth/local_auth.dart';
import 'package:crypto/crypto.dart';

import '../data/secure_vault.dart';
import '../device/screen_security.dart';
import '../domain/security_event.dart';

/// PIN / biometric app lock with inactivity and background locking.
class AppLockController extends ChangeNotifier with WidgetsBindingObserver {
  AppLockController({
    required SecureVault vault,
    SecurityAuditLog? audit,
    LocalAuthentication? auth,
    ScreenSecurity? screenSecurity,
    this.lockAfter = const Duration(minutes: 2),
  })  : _vault = vault,
        _audit = audit,
        _auth = auth ?? LocalAuthentication(),
        _screen = screenSecurity ?? ScreenSecurity();

  final SecureVault _vault;
  final SecurityAuditLog? _audit;
  final LocalAuthentication _auth;
  final ScreenSecurity _screen;
  final Duration lockAfter;

  static const _pinHashKey = 'pulse_app_lock_pin_hash';
  static const _enabledKey = 'pulse_app_lock_enabled';
  static const _biometricsKey = 'pulse_app_lock_biometrics';
  static const _hidePreviewKey = 'pulse_app_lock_hide_preview';
  static const _blockScreenshotsKey = 'pulse_block_screenshots';

  bool enabled = false;
  bool biometricsEnabled = false;
  bool hideAppPreview = true;
  bool blockScreenshots = false;
  bool locked = false;
  bool loaded = false;
  DateTime? _lastActive;

  Future<void> init() async {
    enabled = (await _vault.read(_enabledKey)) == '1';
    biometricsEnabled = (await _vault.read(_biometricsKey)) == '1';
    hideAppPreview = (await _vault.read(_hidePreviewKey)) != '0';
    blockScreenshots = (await _vault.read(_blockScreenshotsKey)) == '1';
    locked = enabled;
    loaded = true;
    WidgetsBinding.instance.addObserver(this);
    await _screen.setSecure(blockScreenshots || (enabled && hideAppPreview));
    notifyListeners();
  }

  void disposeController() {
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!enabled) return;
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      _lastActive = DateTime.now();
      if (hideAppPreview) {
        locked = true;
        notifyListeners();
        _audit?.record(SecurityEventType.lock, detail: 'background');
      }
    } else if (state == AppLifecycleState.resumed) {
      final last = _lastActive;
      if (last != null && DateTime.now().difference(last) >= lockAfter) {
        locked = true;
        notifyListeners();
      }
    }
  }

  void markActive() {
    _lastActive = DateTime.now();
  }

  Future<bool> canUseBiometrics() async {
    try {
      return await _auth.canCheckBiometrics || await _auth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  Future<void> enableWithPin(String pin) async {
    if (pin.length < 4) throw ArgumentError('PIN must be at least 4 digits');
    await _vault.write(_pinHashKey, _hashPin(pin));
    await _vault.write(_enabledKey, '1');
    enabled = true;
    locked = false;
    await _screen.setSecure(blockScreenshots || hideAppPreview);
    notifyListeners();
    await _audit?.record(SecurityEventType.lock, detail: 'enabled');
  }

  Future<void> disable(String pin) async {
    if (!await verifyPin(pin)) {
      throw StateError('Incorrect PIN');
    }
    await _vault.delete(_pinHashKey);
    await _vault.write(_enabledKey, '0');
    enabled = false;
    locked = false;
    await _screen.setSecure(blockScreenshots);
    notifyListeners();
  }

  Future<void> setBiometrics(bool v) async {
    biometricsEnabled = v;
    await _vault.write(_biometricsKey, v ? '1' : '0');
    notifyListeners();
  }

  Future<void> setHideAppPreview(bool v) async {
    hideAppPreview = v;
    await _vault.write(_hidePreviewKey, v ? '1' : '0');
    await _screen.setSecure(blockScreenshots || (enabled && hideAppPreview));
    notifyListeners();
  }

  Future<void> setBlockScreenshots(bool v) async {
    blockScreenshots = v;
    await _vault.write(_blockScreenshotsKey, v ? '1' : '0');
    await _screen.setSecure(blockScreenshots || (enabled && hideAppPreview));
    notifyListeners();
  }

  Future<bool> verifyPin(String pin) async {
    final stored = await _vault.read(_pinHashKey);
    if (stored == null) return false;
    final ok = stored == _hashPin(pin);
    if (!ok) {
      await _audit?.record(SecurityEventType.unlockFailed, detail: 'pin');
      HapticFeedback.heavyImpact();
    }
    return ok;
  }

  Future<bool> unlockWithPin(String pin) async {
    if (!await verifyPin(pin)) return false;
    locked = false;
    _lastActive = DateTime.now();
    notifyListeners();
    await _audit?.record(SecurityEventType.unlock, detail: 'pin');
    return true;
  }

  Future<bool> unlockWithBiometrics() async {
    if (!biometricsEnabled) return false;
    try {
      final ok = await _auth.authenticate(
        localizedReason: 'Unlock Pulse',
        options: const AuthenticationOptions(biometricOnly: true, stickyAuth: true),
      );
      if (ok) {
        locked = false;
        _lastActive = DateTime.now();
        notifyListeners();
        await _audit?.record(SecurityEventType.unlock, detail: 'biometric');
      } else {
        await _audit?.record(SecurityEventType.unlockFailed, detail: 'biometric');
      }
      return ok;
    } catch (_) {
      await _audit?.record(SecurityEventType.unlockFailed, detail: 'biometric_error');
      return false;
    }
  }

  void lockNow() {
    if (!enabled) return;
    locked = true;
    notifyListeners();
    _audit?.record(SecurityEventType.lock, detail: 'manual');
  }

  static String _hashPin(String pin) {
    final digest = sha256.convert(utf8.encode('pulse.pin.v1:$pin'));
    return digest.toString();
  }
}
