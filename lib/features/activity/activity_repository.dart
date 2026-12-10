/// Reads the generated operations ledger and the optional seat-failure log from their source refs.
library;

import 'dart:convert';

import '../../data/github/github_client.dart';
import '../../domain/github/github_errors.dart';
import '../tasks/task_repository.dart';
import 'activity_models.dart';

class ActivityRepository {
  ActivityRepository({
    required GitHubClient client,
    TaskRepository? tasks,
  })  : _client = client,
        _tasks = tasks;

  final GitHubClient _client;
  final TaskRepository? _tasks;

  Future<ActivitySnapshot> load(String repository) async {
    final name = repository.trim();
    if (!RegExp(r'^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$').hasMatch(name)) {
      throw const FormatException('Repository must use owner/name format.');
    }
    final repoResponse = await _client.getRest('/repos/$name');
    final repoData = repoResponse.data;
    if (repoData is! Map<String, dynamic> || repoData['default_branch'] is! String) {
      throw const FormatException('GitHub did not return the repository default branch.');
    }
    final defaultBranch = repoData['default_branch'] as String;

    final ledgerFuture = _readFile(name, '.ops/LEDGER.md', 'ops-ledger');
    final failuresFuture = _readOptionalFile(
      name,
      '.ops/SEAT_FAILURES.log',
      defaultBranch,
    );
    final contents = await Future.wait<String?>([
      ledgerFuture,
      failuresFuture,
    ]);
    final ledger = contents[0];
    if (ledger == null) {
      throw const FormatException('The generated operations ledger is unavailable.');
    }

    final updated = <String, String>{};
    final taskReader = _tasks;
    if (taskReader != null) {
      try {
        final snapshot = await taskReader.load(name, forceRefresh: true);
        for (final card in snapshot.cards) {
          if (card.updated.isNotEmpty) updated[card.id] = card.updated;
        }
      } catch (_) {
        // Ledger and failure events remain useful when task-card metadata is unavailable.
      }
    }

    final events = <ActivityEvent>[
      ..._parseFailures(name, defaultBranch, contents[1] ?? ''),
      ..._parseLedger(name, defaultBranch, ledger, updated),
    ];
    return ActivitySnapshot(
      repository: name,
      defaultBranch: defaultBranch,
      events: List<ActivityEvent>.unmodifiable(events),
      fetchedAt: DateTime.now().toUtc(),
      seatFailureLogFound: contents[1] != null,
    );
  }

  Future<String> _readFile(String repository, String path, String ref) async {
    final response = await _client.getRest(
      '/repos/$repository/contents/$path',
      queryParameters: {'ref': ref},
    );
    return _decodeContents(response.data, path);
  }

  Future<String?> _readOptionalFile(String repository, String path, String ref) async {
    try {
      return await _readFile(repository, path, ref);
    } on GitHubApiException catch (error) {
      if (error.statusCode == 404) return null;
      rethrow;
    }
  }

  String _decodeContents(Object? raw, String path) {
    if (raw is! Map<String, dynamic> || raw['content'] is! String) {
      throw FormatException('GitHub returned no content for $path.');
    }
    final encoded = (raw['content'] as String).replaceAll(RegExp(r'\s'), '');
    try {
      return utf8.decode(base64Decode(encoded));
    } on FormatException {
      throw FormatException('GitHub returned invalid base64 content for $path.');
    }
  }

  List<ActivityEvent> _parseLedger(
    String repository,
    String defaultBranch,
    String markdown,
    Map<String, String> updated,
  ) {
    final events = <ActivityEvent>[];
    var section = '';
    List<String> headers = const <String>[];
    final source = Uri.https(
      'github.com',
      '/$repository/blob/ops-ledger/.ops/LEDGER.md',
    );
    for (final rawLine in markdown.split('\n')) {
      final line = rawLine.trim();
      if (line.startsWith('## ')) {
        section = line.substring(3).split(' - ').first.trim();
        headers = const <String>[];
        continue;
      }
      if (!line.startsWith('|')) continue;
      final cells = _cells(line);
      if (cells.isEmpty) continue;
      if (cells.first.toLowerCase() == 'task') {
        headers = cells.map((value) => value.toLowerCase()).toList();
        continue;
      }
      if (!RegExp(r'^T-\d+$').hasMatch(cells.first)) continue;
      final values = <String, String>{};
      for (var i = 0; i < headers.length && i < cells.length; i++) {
        values[headers[i]] = cells[i];
      }
      final taskId = cells.first;
      final title = values['title'] ?? (cells.length > 1 ? cells[1] : taskId);
      final seat = values['seat'] ?? '';
      final resultParts = <String>[];
      for (final key in const <String>['ci', 'evidence', 'note']) {
        final value = values[key];
        if (value != null && value.isNotEmpty) resultParts.add('$key: $value');
      }
      events.add(ActivityEvent(
        id: 'ledger:$taskId:$section',
        kind: ActivityEventKind.ledgerTask,
        taskId: taskId,
        title: title,
        status: section,
        seat: seat,
        dateLabel: updated[taskId] ?? '',
        result: resultParts.join(' · '),
        sourceUrl: Uri.https(
          'github.com',
          '/$repository/blob/$defaultBranch/.ops/tasks/$taskId.md',
        ),
        sourceLabel: source.toString(),
      ));
    }
    return events;
  }

  List<ActivityEvent> _parseFailures(
    String repository,
    String defaultBranch,
    String contents,
  ) {
    final events = <ActivityEvent>[];
    final source = Uri.https(
      'github.com',
      '/$repository/blob/$defaultBranch/.ops/SEAT_FAILURES.log',
    );
    for (final rawLine in contents.split('\n')) {
      final line = rawLine.trim();
      if (line.isEmpty || line.startsWith('#')) continue;
      final match = RegExp(
        r'^(\S+)\s+seat=(\S+)\s+task=(\S+)\s+reason=(\S+)$',
      ).firstMatch(line);
      if (match == null) continue;
      final timestamp = match.group(1) ?? '';
      final seat = match.group(2) ?? '';
      final taskId = match.group(3) ?? '';
      final reason = match.group(4) ?? '';
      events.add(ActivityEvent(
        id: 'seat-failure:$timestamp:$seat:$taskId',
        kind: ActivityEventKind.seatFailure,
        taskId: taskId,
        title: 'Seat failure · $reason',
        status: reason,
        seat: seat,
        dateLabel: timestamp,
        result: line,
        sourceUrl: source,
        sourceLabel: source.toString(),
      ));
    }
    return events;
  }

  List<String> _cells(String line) {
    final cells = line.split('|').map((value) => value.trim()).toList();
    if (cells.isNotEmpty && cells.first.isEmpty) cells.removeAt(0);
    if (cells.isNotEmpty && cells.last.isEmpty) cells.removeLast();
    return cells;
  }
}
