/// The saved state of the app: language and the selected repository.
/// It owns the only writer of [AppLanguage.code] outside the tests, so the strings table and the
/// widgets always agree on the direction.
library;

import 'package:flutter/foundation.dart';

import '../domain/language.dart';
import 'storage.dart';

class AppSettings extends ChangeNotifier {
  AppSettings(this._storage, {String language = 'ar'}) : _language = language;

  static const String languageKey = 'settings.language';
  static const String repositoryKey = 'settings.repository';
  static const String notificationsKey = 'settings.notifications';

  final KeyValueStorage _storage;
  String _language;
  String? _repository;
  bool _notificationsEnabled = true;

  String get language => _language;

  String? get repository => _repository;

  /// The app preference for notifications. It is not the system permission: the app never asks
  /// for the permission by itself, the owner does it with one tap.
  bool get notificationsEnabled => _notificationsEnabled;

  /// The storage the app opened at start-up. A feature that keeps something between sessions
  /// uses this one, so the app never opens a second store.
  KeyValueStorage get storage => _storage;

  bool get isArabic => _language != 'en';

  /// Reads what was saved before the first frame. Missing or invalid values keep the defaults.
  Future<void> load() async {
    final saved = await _storage.read(languageKey);
    if (saved == 'ar' || saved == 'en') {
      _language = saved!;
    }
    final repo = await _storage.read(repositoryKey);
    _repository = (repo == null || repo.trim().isEmpty) ? null : repo.trim();
    final notifications = await _storage.read(notificationsKey);
    if (notifications == 'true') {
      _notificationsEnabled = true;
    } else if (notifications == 'false') {
      _notificationsEnabled = false;
    }
    AppLanguage.code = _language;
    notifyListeners();
  }

  Future<void> setLanguage(String code) async {
    if ((code != 'ar' && code != 'en') || code == _language) {
      return;
    }
    _language = code;
    AppLanguage.code = code;
    notifyListeners();
    await _storage.write(languageKey, code);
  }

  /// Turns the app preference for notifications on or off.
  Future<void> setNotificationsEnabled(bool value) async {
    if (value == _notificationsEnabled) {
      return;
    }
    _notificationsEnabled = value;
    notifyListeners();
    await _storage.write(notificationsKey, value ? 'true' : 'false');
  }

  /// `owner/name`, or null to forget the selection.
  Future<void> setRepository(String? fullName) async {
    final next = (fullName == null || fullName.trim().isEmpty) ? null : fullName.trim();
    if (next == _repository) {
      return;
    }
    _repository = next;
    notifyListeners();
    await _storage.write(repositoryKey, next ?? '');
  }
}
