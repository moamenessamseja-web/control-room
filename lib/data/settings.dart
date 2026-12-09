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

  final KeyValueStorage _storage;
  String _language;
  String? _repository;

  String get language => _language;

  String? get repository => _repository;

  bool get isArabic => _language != 'en';

  /// Reads what was saved before the first frame. Missing or invalid values keep the defaults.
  Future<void> load() async {
    final saved = await _storage.read(languageKey);
    if (saved == 'ar' || saved == 'en') {
      _language = saved!;
    }
    final repo = await _storage.read(repositoryKey);
    _repository = (repo == null || repo.trim().isEmpty) ? null : repo.trim();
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
