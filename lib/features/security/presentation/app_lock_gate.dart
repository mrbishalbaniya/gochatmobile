import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../theme/pulse_theme.dart';
import '../application/app_lock_controller.dart';

/// Full-screen PIN / biometric unlock gate.
class AppLockGate extends StatefulWidget {
  const AppLockGate({super.key, required this.child});

  final Widget child;

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> {
  final _pin = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  Future<void> _tryPin(AppLockController lock) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final ok = await lock.unlockWithPin(_pin.text.trim());
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (!ok) {
        _error = 'Incorrect PIN';
        _pin.clear();
      }
    });
  }

  Future<void> _tryBio(AppLockController lock) async {
    setState(() => _busy = true);
    await lock.unlockWithBiometrics();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final lock = context.watch<AppLockController>();
    if (!lock.loaded || !lock.enabled || !lock.locked) {
      return widget.child;
    }

    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: Material(
            color: PulseColors.surface,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.lock_rounded, size: 48, color: PulseColors.primary),
                    const SizedBox(height: 16),
                    Text('Pulse is locked', style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: 8),
                    const Text(
                      'Enter your PIN or use biometrics to continue',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: PulseColors.onSurfaceVariant),
                    ),
                    const SizedBox(height: 28),
                    TextField(
                      controller: _pin,
                      obscureText: true,
                      keyboardType: TextInputType.number,
                      maxLength: 8,
                      decoration: InputDecoration(
                        labelText: 'PIN',
                        errorText: _error,
                        counterText: '',
                      ),
                      onSubmitted: (_) => _tryPin(lock),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _busy ? null : () => _tryPin(lock),
                      child: const Text('Unlock'),
                    ),
                    if (lock.biometricsEnabled) ...[
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _busy ? null : () => _tryBio(lock),
                        icon: const Icon(Icons.fingerprint),
                        label: const Text('Use biometrics'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
