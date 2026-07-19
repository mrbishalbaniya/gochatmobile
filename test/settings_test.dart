import 'package:flutter_test/flutter_test.dart';
import 'package:pulse_chat/features/settings/application/storage_manager.dart';
import 'package:pulse_chat/features/settings/domain/settings_catalog.dart';

void main() {
  group('SettingsCatalog', () {
    test('search finds privacy and security', () {
      final hits = SettingsCatalog.search('receipt');
      expect(hits.any((e) => e.id == SettingsSectionId.privacy), isTrue);
      expect(SettingsCatalog.search('zzzz').isEmpty, isTrue);
    });

    test('includes core sections', () {
      expect(SettingsCatalog.items.length, greaterThanOrEqualTo(12));
      expect(SettingsCatalog.items.any((e) => e.id == SettingsSectionId.appearance), isTrue);
    });
  });

  group('StorageManager', () {
    test('formats bytes', () {
      expect(StorageManager.formatBytes(500), '500 B');
      expect(StorageManager.formatBytes(2048), contains('KB'));
      expect(StorageManager.formatBytes(3 * 1024 * 1024), contains('MB'));
    });
  });
}
