import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'features/groups/data/groups_repository.dart';
import 'features/notifications/background_sync_manager.dart';
import 'features/notifications/device_token_service.dart';
import 'features/notifications/offline_sync_queue.dart';
import 'features/security/security.dart';
import 'features/settings/settings.dart';
import 'notifications/notification_service.dart';
import 'providers/auth_provider.dart';
import 'providers/call_provider.dart';
import 'providers/chat_provider.dart';
import 'services/api_client.dart';
import 'services/call_api.dart';
import 'services/call_socket.dart';
import 'services/chat_socket.dart';
import 'services/token_store.dart';
import 'theme/theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final vault = SecureVault();
  final tokens = TokenStore(vault: vault);
  final api = ApiClient(tokens, httpClient: PinnedHttpClient());
  final socket = ChatSocket(tokens);
  final callSocket = CallSocket(tokens);
  final callApi = CallApi(tokens);
  final notifications = NotificationService();
  final themeController = ThemeController();
  final deviceTokens = DeviceTokenService(api);
  final syncQueue = OfflineSyncQueue();
  final groupsRepo = GroupsRepository(api);
  final settingsRepo = SettingsRepository(api);
  final chatPrefs = ChatPrefsController();
  final callPrefs = CallPrefsController();
  final a11y = AccessibilityController();
  final language = LanguageController();
  const crypto = PassThroughCryptoService();
  final keyManager = KeyManager(vault);
  final audit = SecurityAuditLog(vault);
  final privacy = PrivacyController(api: api, vault: vault, audit: audit);
  final appLock = AppLockController(vault: vault, audit: audit);
  final sessionSecurity = SessionSecurity(
    tokens: tokens,
    vault: vault,
    syncQueue: syncQueue,
    audit: audit,
    keyManager: keyManager,
  );

  await notifications.init();
  await appLock.init();
  await privacy.load();
  await Future.wait([
    themeController.load(),
    chatPrefs.load(),
    callPrefs.load(),
    a11y.load(),
    language.load(),
  ]);

  final auth = AuthProvider(
    api,
    tokens,
    socket,
    callSocket,
    sessionSecurity: sessionSecurity,
    audit: audit,
  );
  late final ChatProvider chat;
  late final CallProvider calls;
  late final BackgroundSyncManager sync;

  chat = ChatProvider(
    api,
    socket,
    notifications: notifications,
    meIdGetter: () => auth.user?.id,
    syncQueue: syncQueue,
    privacy: privacy,
  );

  calls = CallProvider(
    callApi: callApi,
    callSocket: callSocket,
    notifications: notifications,
    meIdGetter: () => auth.user?.id,
    peerNameResolver: (userId) {
      for (final c in chat.conversations) {
        for (final p in c.peers) {
          if (p.id == userId) return p.displayName.isNotEmpty ? p.displayName : p.username;
        }
      }
      return null;
    },
  );

  sync = BackgroundSyncManager(
    api: api,
    queue: syncQueue,
    onFlushMessages: () => chat.flushPending(),
    onRefreshInbox: () => chat.loadConversations(),
  );

  notifications.onReply = ({required conversationId, required text}) async {
    await chat.replyFromNotification(conversationId, text);
  };

  notifications.router.onCallAction = (action, callId) => calls.handleNotificationAction(action, callId);

  notifications.onTap = ({conversationId, callId, messageId, action, payload}) async {
    if (action == NotificationService.actionAcceptCall || action == NotificationService.actionDeclineCall) {
      await calls.handleNotificationAction(action, callId);
      return;
    }
    if (action == NotificationService.actionMarkRead && conversationId != null) {
      await notifications.cancelConversation(conversationId);
      return;
    }
    if (action == NotificationService.actionMute && conversationId != null) {
      try {
        await api.mute(conversationId, true);
      } catch (_) {}
      await notifications.settings.muteConversation(conversationId, true);
      await notifications.cancelConversation(conversationId);
      await chat.loadConversations();
      return;
    }
  };

  await auth.bootstrap();
  if (auth.user != null) {
    await deviceTokens.register();
    sync.start();
    await sessionSecurity.ensureCryptoReady();
    await notifications.processPendingReplies(notifications.onReply!);
    await notifications.router.flushPending();
  }

  await calls.initRenderers();

  auth.addListener(() {
    if (auth.user != null) {
      deviceTokens.register();
      sync.start();
      sessionSecurity.ensureCryptoReady();
      privacy.load();
      notifications.router.flushPending();
    } else {
      sync.stop();
    }
  });

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: auth),
        ChangeNotifierProvider.value(value: chat),
        ChangeNotifierProvider.value(value: calls),
        ChangeNotifierProvider.value(value: themeController),
        ChangeNotifierProvider.value(value: notifications.settings),
        ChangeNotifierProvider.value(value: privacy),
        ChangeNotifierProvider.value(value: appLock),
        ChangeNotifierProvider.value(value: chatPrefs),
        ChangeNotifierProvider.value(value: callPrefs),
        ChangeNotifierProvider.value(value: a11y),
        ChangeNotifierProvider.value(value: language),
        Provider.value(value: api),
        Provider.value(value: socket),
        Provider.value(value: notifications),
        Provider.value(value: deviceTokens),
        Provider.value(value: sync),
        Provider.value(value: syncQueue),
        Provider.value(value: groupsRepo),
        Provider.value(value: settingsRepo),
        Provider<CryptoService>.value(value: crypto),
        Provider.value(value: keyManager),
        Provider.value(value: sessionSecurity),
        Provider.value(value: vault),
      ],
      child: const PulseApp(),
    ),
  );
}
