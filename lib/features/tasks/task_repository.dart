import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../data/github/github_client.dart';
import '../../domain/ops/front_matter_parser.dart';
import '../../domain/ops/ops_ledger.dart';
import '../../domain/ops/task_card.dart';

abstract class TaskCache {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

class PreferencesTaskCache implements TaskCache {
  PreferencesTaskCache(this._preferences);
  final SharedPreferences _preferences;

  static Future<PreferencesTaskCache> open() async =>
      PreferencesTaskCache(await SharedPreferences.getInstance());

  @override
  Future<String?> read(String key) async => _preferences.getString(key);

  @override
  Future<void> write(String key, String value) async {
    await _preferences.setString(key, value);
  }
}

class TaskSnapshot {
  const TaskSnapshot({
    required this.repository,
    required this.cards,
    required this.ledger,
    required this.fetchedAt,
    required this.isCached,
    this.warning,
  });

  final String repository;
  final List<TaskCard> cards;
  final Map<String, TaskStatus> ledger;
  final DateTime fetchedAt;
  final bool isCached;
  final String? warning;
}

class TaskRepository {
  TaskRepository({
    required GitHubClient client,
    required TaskCache cache,
    FrontMatterParser parser = const FrontMatterParser(),
    OpsLedger ledgerParser = const OpsLedger(),
  })  : _client = client,
        _cache = cache,
        _parser = parser,
        _ledgerParser = ledgerParser;

  final GitHubClient _client;
  final TaskCache _cache;
  final FrontMatterParser _parser;
  final OpsLedger _ledgerParser;

  String _cacheKey(String repository) =>
      'control_room.tasks.v1.' + repository.toLowerCase();

  Future<TaskSnapshot> load(String repository, {bool forceRefresh = false}) async {
    final normalized = repository.trim();
    if (!RegExp(r'^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$').hasMatch(normalized)) {
      throw const FormatException('Repository must use owner/name format.');
    }
    if (!forceRefresh) {
      final cached = await _readCache(normalized);
      if (cached != null) return cached;
    }
    try {
      final fresh = await _fetch(normalized);
      await _writeCache(fresh);
      return fresh;
    } catch (error) {
      final cached = await _readCache(normalized);
      if (cached != null) {
        return TaskSnapshot(
          repository: cached.repository,
          cards: cached.cards,
          ledger: cached.ledger,
          fetchedAt: cached.fetchedAt,
          isCached: true,
          warning: error.toString(),
        );
      }
      rethrow;
    }
  }

  Future<TaskSnapshot> _fetch(String repository) async {
    final repoResponse = await _client.getRest('/repos/' + repository);
    final repoData = repoResponse.data;
    if (repoData is! Map<String, dynamic> || repoData['default_branch'] is! String) {
      throw const FormatException('GitHub did not return the repository default branch.');
    }
    final defaultBranch = repoData['default_branch'] as String;
    final treeResponse = await _client.getRest(
      '/repos/' + repository + '/git/trees/' + Uri.encodeComponent(defaultBranch),
      queryParameters: const {'recursive': '1'},
    );
    final treeData = treeResponse.data;
    if (treeData is! Map<String, dynamic> || treeData['tree'] is! List) {
      throw const FormatException('GitHub did not return the repository file tree.');
    }

    final paths = (treeData['tree'] as List)
        .whereType<Map<String, dynamic>>()
        .where((entry) => entry['type'] == 'blob' && entry['path'] is String)
        .map((entry) => entry['path'] as String)
        .where((path) => RegExp(r'^\.ops/tasks/[^/]+\.md$').hasMatch(path))
        .toList()
      ..sort();

    final cards = <TaskCard>[];
    for (final path in paths) {
      final response = await _client.getRest(
        '/repos/' + repository + '/contents/' + path.split('/').map(Uri.encodeComponent).join('/'),
        queryParameters: {'ref': defaultBranch},
      );
      final data = response.data;
      if (data is! Map<String, dynamic> || data['content'] is! String) continue;
      final encoded = (data['content'] as String).replaceAll(RegExp(r'\s'), '');
      final markdown = utf8.decode(base64Decode(encoded));
      try {
        cards.add(_parser.parseTaskCard(markdown));
      } on FormatException {
        // Malformed cards are skipped, never converted into guessed tasks.
      }
    }

    var ledger = const <String, TaskStatus>{};
    try {
      final response = await _client.getRest(
        '/repos/' + repository + '/contents/.ops/LEDGER.md',
        queryParameters: const {'ref': 'ops-ledger'},
      );
      final data = response.data;
      if (data is Map<String, dynamic> && data['content'] is String) {
        final encoded = (data['content'] as String).replaceAll(RegExp(r'\s'), '');
        ledger = _ledgerParser.parse(utf8.decode(base64Decode(encoded)));
      }
    } catch (_) {
      // The ledger is optional; explicit card states remain available.
    }

    return TaskSnapshot(
      repository: repository,
      cards: List.unmodifiable(cards),
      ledger: Map.unmodifiable(ledger),
      fetchedAt: DateTime.now().toUtc(),
      isCached: false,
    );
  }

  Future<TaskSnapshot?> _readCache(String repository) async {
    final raw = await _cache.read(_cacheKey(repository));
    if (raw == null) return null;
    try {
      final data = jsonDecode(raw);
      if (data is! Map<String, dynamic> ||
          data['cards'] is! List ||
          data['ledger'] is! Map<String, dynamic>) {
        return null;
      }
      final cards = <TaskCard>[];
      for (final item in data['cards'] as List) {
        if (item is Map<String, dynamic> && item['markdown'] is String) {
          cards.add(_parser.parseTaskCard(item['markdown'] as String));
        }
      }
      final ledger = <String, TaskStatus>{};
      for (final entry in (data['ledger'] as Map<String, dynamic>).entries) {
        for (final status in TaskStatus.values) {
          if (status.name == entry.value) ledger[entry.key] = status;
        }
      }
      return TaskSnapshot(
        repository: repository,
        cards: List.unmodifiable(cards),
        ledger: Map.unmodifiable(ledger),
        fetchedAt: DateTime.tryParse(data['fetchedAt'] as String? ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
        isCached: true,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeCache(TaskSnapshot snapshot) async {
    final cards = <Map<String, String>>[];
    for (final card in snapshot.cards) {
      cards.add({'markdown': _serializeCard(card)});
    }
    await _cache.write(
      _cacheKey(snapshot.repository),
      jsonEncode({
        'fetchedAt': snapshot.fetchedAt.toIso8601String(),
        'cards': cards,
        'ledger': snapshot.ledger.map((key, value) => MapEntry(key, value.name)),
      }),
    );
  }

  String _serializeCard(TaskCard card) {
    final lines = <String>['---'];
    for (final entry in card.fields.entries) {
      final value = entry.value;
      if (value is List) {
        lines.add(entry.key + ': [' +
            value.map((v) => '"' + v.toString().replaceAll('"', r'\"') + '"').join(', ') +
            ']');
      } else if (value == null) {
        lines.add(entry.key + ': null');
      } else {
        final text = value.toString();
        lines.add(entry.key + ': "' +
            text.replaceAll(r'\', r'\\').replaceAll('"', r'\"') +
            '"');
      }
    }
    lines.add('---');
    if (card.body.isNotEmpty) lines.add(card.body);
    return lines.join('\n');
  }
}
