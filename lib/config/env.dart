/// Public runtime config only — never put DB/JWT/Redis secrets in the app.
class Env {
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://gochatbackend-jpj7.onrender.com/api/v1',
  );

  static const wsUrl = String.fromEnvironment(
    'WS_URL',
    defaultValue: 'wss://gochatbackend-jpj7.onrender.com/ws',
  );

  static const callApiUrl = String.fromEnvironment(
    'CALL_API_URL',
    defaultValue: 'https://gochatbackend-jpj7.onrender.com/api/v1',
  );

  static const callWsUrl = String.fromEnvironment(
    'CALL_WS_URL',
    defaultValue: 'wss://gochatbackend-jpj7.onrender.com/ws/calls',
  );
}
