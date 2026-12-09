/// Cache for the last successful Actions read, so the screen can show something real
/// while the network is down or slow.
library;

import 'package:shared_preferences/shared_preferences.dart';

abstract class ActionsCache {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

/// SharedPreferences-backed cache. Holds public CI data only, never a token.
class PreferencesActionsCache implements ActionsCache {
  PreferencesActionsCache(this._preferences);

  final SharedPreferences _preferences;

  static Future<PreferencesActionsCache> open() async =>
      PreferencesActionsCache(await SharedPreferences.getInstance());

  @override
  Future<String?> read(String key) async => _preferences.getString(key);

  @override
  Future<void> write(String key, String value) async {
    await _preferences.setString(key, value);
  }
}