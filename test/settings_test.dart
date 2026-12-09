import 'package:control_room/data/settings.dart';
import 'package:control_room/data/storage.dart';
import 'package:control_room/domain/language.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => AppLanguage.code = 'ar');

  test('defaults to Arabic and writes the chosen language', () async {
    final storage = MemoryStorage();
    final settings = AppSettings(storage);
    expect(settings.language, 'ar');
    await settings.setLanguage('en');
    expect(settings.language, 'en');
    expect(AppLanguage.code, 'en');
    expect(await storage.read(AppSettings.languageKey), 'en');
  });

  test('a saved language is restored on load', () async {
    final storage = MemoryStorage();
    await storage.write(AppSettings.languageKey, 'en');
    final settings = AppSettings(storage);
    await settings.load();
    expect(settings.language, 'en');
    expect(AppLanguage.code, 'en');
  });

  test('an invalid language is ignored', () async {
    final settings = AppSettings(MemoryStorage());
    await settings.setLanguage('fr');
    expect(settings.language, 'ar');
    expect(AppLanguage.code, 'ar');
  });

  test('the repository name is trimmed and can be cleared', () async {
    final storage = MemoryStorage();
    final settings = AppSettings(storage);
    await settings.setRepository('  moamenessamseja-web/control-room  ');
    expect(settings.repository, 'moamenessamseja-web/control-room');
    await settings.setRepository('');
    expect(settings.repository, isNull);
  });
}
