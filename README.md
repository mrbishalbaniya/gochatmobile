# gochatmobile

Flutter mobile client for **Pulse Chat** — same design language as [gochatfrontend](https://github.com/mrbishalbaniya/gochatfrontend) and the same backend as [gochatbackend](https://github.com/mrbishalbaniya/gochatbackend).

## Setup

```bash
flutter pub get
flutter run
```

## Config (public URLs only)

Defaults point at production:

| Key | Default |
|-----|---------|
| `API_BASE_URL` | `https://gochatbackend-jpj7.onrender.com/api/v1` |
| `WS_URL` | `wss://gochatbackend-jpj7.onrender.com/ws` |

```bash
flutter run \
  --dart-define=API_BASE_URL=https://gochatbackend-jpj7.onrender.com/api/v1 \
  --dart-define=WS_URL=wss://gochatbackend-jpj7.onrender.com/ws
```

Do **not** put database, JWT, or Redis secrets in this app.

## CI/CD

GitHub Actions on `main`:

1. **CI** — `flutter analyze`, `flutter test`, debug APK artifact  
2. **Deploy** — release APK artifact (download from the Actions run)

Optional repo variables: `API_BASE_URL`, `WS_URL`.

## Features (MVP)

- Login / register  
- Conversation list (all / unread / archived)  
- Search users → start direct chat  
- Create group  
- Real-time messages via WebSocket  
- Typing indicators, presence, read receipts  
- **Android notifications** with **inline Reply**  
- **Voice & video calls** (WebRTC)  
- **Screen share** during video calls  
- Mute / archive / clear history  
- Settings + logout  

> Note: Notifications work while the app process is alive (foreground/background with open WS). Full killed-state push needs FCM on the backend (not shipped yet — web uses VAPID only).
