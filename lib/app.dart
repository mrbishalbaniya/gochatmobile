import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/auth_provider.dart';
import 'screens/auth_screen.dart';
import 'screens/call_screen.dart';
import 'screens/inbox_screen.dart';
import 'theme/pulse_theme.dart';

class PulseApp extends StatelessWidget {
  const PulseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pulse Chat',
      debugShowCheckedModeBanner: false,
      theme: PulseTheme.dark(),
      builder: (context, child) {
        return Stack(
          children: [
            child ?? const SizedBox.shrink(),
            const CallOverlay(),
          ],
        );
      },
      home: const _Root(),
    );
  }
}

class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (auth.loading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: PulseColors.primary),
        ),
      );
    }
    if (auth.user == null) return const AuthScreen();
    return const InboxScreen();
  }
}
