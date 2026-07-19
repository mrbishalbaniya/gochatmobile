import 'package:flutter_test/flutter_test.dart';
import 'package:pulse_chat/features/settings/application/chat_prefs_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ChatPrefsController', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('persists enterToSend and fontScale', () async {
      final a = ChatPrefsController();
      await a.load();
      await a.setEnterToSend(false);
      await a.setFontScale(1.2);

      final b = ChatPrefsController();
      await b.load();
      expect(b.enterToSend, isFalse);
      expect(b.fontScale, closeTo(1.2, 0.001));
    });

    test('clamps fontScale', () async {
      final c = ChatPrefsController();
      await c.load();
      await c.setFontScale(9);
      expect(c.fontScale, 1.4);
    });
  });
}
