import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'features/notifications/deep_link_router.dart';
import 'features/security/presentation/app_lock_gate.dart';
import 'features/settings/application/accessibility_controller.dart';
import 'features/settings/application/language_controller.dart';
import 'providers/auth_provider.dart';
import 'screens/auth_screen.dart';
import 'screens/call_screen.dart';
import 'screens/inbox_screen.dart';
import 'theme/pulse_theme.dart';
import 'theme/theme_controller.dart';

class PulseApp extends StatelessWidget {
  const PulseApp({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeController>();
    final a11y = context.watch<AccessibilityController>();
    final language = context.watch<LanguageController>();

    var dark = PulseTheme.dark(seed: theme.accent);
    if (theme.amoled) {
      dark = dark.copyWith(
        scaffoldBackgroundColor: Colors.black,
        canvasColor: Colors.black,
        cardColor: const Color(0xFF0A0A0A),
      );
    }

    return MaterialApp(
      navigatorKey: appNavigatorKey,
      title: 'Pulse Chat',
      debugShowCheckedModeBanner: false,
      theme: PulseTheme.light(seed: theme.accent),
      darkTheme: dark,
      themeMode: theme.mode,
      locale: language.locale,
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        final scaled = mq.copyWith(
          textScaler: TextScaler.linear(a11y.textScale * mq.textScaler.scale(1)),
          boldText: a11y.boldText || mq.boldText,
          disableAnimations: a11y.reduceMotion || mq.disableAnimations,
          highContrast: a11y.highContrast || mq.highContrast,
        );
        return MediaQuery(
          data: scaled,
          child: AppLockGate(
            child: Stack(
        fit: StackFit.expand,
        children: [
          child ?? const SizedBox.shrink(),
          const CallOverlay(),
        ],
      ),
          ),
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
      return Scaffold(
        body: Center(
          child: CircularProgressIndicator(
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      );
    }
    if (auth.user == null) return const AuthScreen();
    return const InboxScreen();
  }
}
