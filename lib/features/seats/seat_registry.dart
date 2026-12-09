import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class SeatConfig {
  const SeatConfig({
    required this.id,
    required this.label,
    required this.launchUri,
  });

  final String id;
  final String label;
  final String launchUri;

  bool get hasLaunchTarget => launchUri.isNotEmpty;

  SeatConfig copyWith({String? label, String? launchUri}) => SeatConfig(
        id: id,
        label: label ?? this.label,
        launchUri: launchUri ?? this.launchUri,
      );
}

abstract class SeatRegistryStore {
  Future<String?> read();
  Future<void> write(String value);
}

class PreferencesSeatRegistryStore implements SeatRegistryStore {
  PreferencesSeatRegistryStore(this._preferences);

  static const String storageKey = 'control_room.seat_registry.v1';
  final SharedPreferences _preferences;

  static Future<PreferencesSeatRegistryStore> open() async =>
      PreferencesSeatRegistryStore(await SharedPreferences.getInstance());

  @override
  Future<String?> read() async => _preferences.getString(storageKey);

  @override
  Future<void> write(String value) async {
    if (!await _preferences.setString(storageKey, value)) {
      throw StateError('Could not save the local seat registry.');
    }
  }
}

class MemorySeatRegistryStore implements SeatRegistryStore {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String value) async {
    this.value = value;
  }
}

/// Local-only mapping. The source registry remains anonymous and is never written to GitHub.
class SeatRegistry {
  SeatRegistry(this._store);

  static const List<String> seatIds = <String>[
    'seatA',
    'seatB',
    'seatC',
    'seatD',
    'seatE',
    'seatF',
    'seatG',
    'seatH',
    'seatI',
    'seatJ',
    'seatK',
    'seatL',
  ];

  static const int _version = 1;
  final SeatRegistryStore _store;
  final Map<String, SeatConfig> _configs = <String, SeatConfig>{};
  final Set<String> _acknowledgedTasks = <String>{};

  List<SeatConfig> get seats => List<SeatConfig>.unmodifiable(
        seatIds.map((id) => _configs[id] ?? SeatConfig(id: id, label: id, launchUri: '')),
      );

  bool isAcknowledged(String taskId) => _acknowledgedTasks.contains(taskId);

  Future<void> load() async {
    _configs.clear();
    _acknowledgedTasks.clear();
    for (final id in seatIds) {
      _configs[id] = SeatConfig(id: id, label: id, launchUri: '');
    }

    final raw = await _store.read();
    if (raw == null || raw.trim().isEmpty) return;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic> || decoded['version'] != _version) return;

      final entries = decoded['seats'];
      if (entries is List) {
        for (final entry in entries) {
          if (entry is! Map<String, dynamic>) continue;
          final id = entry['id'];
          if (id is! String || !seatIds.contains(id)) continue;
          final label = entry['label'];
          final launchUri = entry['launchUri'];
          _configs[id] = SeatConfig(
            id: id,
            label: label is String && label.trim().isNotEmpty ? label.trim() : id,
            launchUri: launchUri is String && _isAllowedUri(launchUri) ? launchUri : '',
          );
        }
      }

      final acknowledged = decoded['acknowledgedTasks'];
      if (acknowledged is List) {
        for (final value in acknowledged.whereType<String>()) {
          if (RegExp(r'^T-[0-9]{2}$').hasMatch(value)) {
            _acknowledgedTasks.add(value);
          }
        }
      }
    } on FormatException {
      // Corrupt local preferences fall back to the anonymous defaults.
    }
  }

  Future<void> configure({
    required String seatId,
    required String label,
    required String launchUri,
  }) async {
    if (!seatIds.contains(seatId)) {
      throw ArgumentError.value(seatId, 'seatId', 'Unknown anonymous seat.');
    }
    final cleanLabel = label.trim();
    final cleanUri = launchUri.trim();
    if (cleanLabel.length > 60) {
      throw ArgumentError.value(label, 'label', 'Label must be 60 characters or fewer.');
    }
    if (cleanUri.isNotEmpty && !_isAllowedUri(cleanUri)) {
      throw ArgumentError.value(launchUri, 'launchUri', 'Enter a valid app link or http(s) URL.');
    }

    final next = SeatConfig(
      id: seatId,
      label: cleanLabel.isEmpty ? seatId : cleanLabel,
      launchUri: cleanUri,
    );
    await _persist(configOverride: next);
    _configs[seatId] = next;
  }

  Future<void> acknowledge(String taskId) async {
    if (!RegExp(r'^T-[0-9]{2}$').hasMatch(taskId)) {
      throw ArgumentError.value(taskId, 'taskId', 'Expected a task id such as T-04.');
    }
    final next = <String>{..._acknowledgedTasks, taskId};
    await _persist(acknowledgedOverride: next);
    _acknowledgedTasks
      ..clear()
      ..addAll(next);
  }

  Future<void> _persist({
    SeatConfig? configOverride,
    Set<String>? acknowledgedOverride,
  }) async {
    final configs = <Map<String, String>>[];
    for (final id in seatIds) {
      final config = id == configOverride?.id
          ? configOverride!
          : _configs[id] ?? SeatConfig(id: id, label: id, launchUri: '');
      configs.add(<String, String>{
        'id': id,
        'label': config.label,
        'launchUri': config.launchUri,
      });
    }
    await _store.write(jsonEncode(<String, Object>{
      'version': _version,
      'seats': configs,
      'acknowledgedTasks': (acknowledgedOverride ?? _acknowledgedTasks).toList()..sort(),
    }));
  }

  bool _isAllowedUri(String value) {
    if (value.length > 2048) return false;
    final uri = Uri.tryParse(value);
    if (uri == null || !uri.hasScheme || uri.scheme.isEmpty) return false;
    if (uri.userInfo.isNotEmpty) return false;
    const denied = <String>{'javascript', 'data', 'file', 'content'};
    return !denied.contains(uri.scheme.toLowerCase());
  }
}
