/// The identity of every event the owner was already told about.
///
/// The set is persisted, so a notification is never repeated after the app is closed, after the
/// phone is restarted or after another sync.
library;

import 'dart:convert';

class NotifiedEvents {
  NotifiedEvents(Iterable<String> ids) : _ids = <String>{...ids};

  final Set<String> _ids;

  /// Reads the set from its stored form. A damaged value is read as an empty set, so the owner
  /// is told again instead of being left with a silent inbox.
  factory NotifiedEvents.fromJson(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return NotifiedEvents(const <String>[]);
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return NotifiedEvents(const <String>[]);
      return NotifiedEvents(decoded.whereType<String>());
    } on FormatException {
      return NotifiedEvents(const <String>[]);
    }
  }

  bool contains(String id) => _ids.contains(id);

  /// Records an event. Returns true when it was not known before.
  bool remember(String id) {
    if (_ids.contains(id)) return false;
    _ids.add(id);
    return true;
  }

  int get length => _ids.length;

  bool get isEmpty => _ids.isEmpty;

  List<String> get ids => List<String>.unmodifiable(_ids);

  String toJson() => jsonEncode(_ids.toList()..sort());
}
