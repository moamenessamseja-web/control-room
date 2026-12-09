/// The on-device implementation of [KeyValueStorage] (Android SharedPreferences).
/// Only non-secret values live here: language, the selected repository name. The GitHub token
/// goes to Android secure storage in T-02, never here.
library;

import 'package:shared_preferences/shared_preferences.dart';

import 'storage.dart';

class PrefsStorage implements KeyValueStorage {
  PrefsStorage(this._prefs);

  final SharedPreferences _prefs;

  /// Returns null when the platform channel is unavailable, so the caller can fall back to
  /// [MemoryStorage] instead of crashing on start.
  static Future<PrefsStorage?> open() async {
    try {
      return PrefsStorage(await SharedPreferences.getInstance());
    } catch (_) {
      return null;
    }
  }

  @override
  Future<String?> read(String key) async => _prefs.getString(key);

  @override
  Future<void> write(String key, String value) async {
    await _prefs.setString(key, value);
  }
}
