/// Gathers what the inbox needs from the real sources: the task cards and the ledger, the
/// workflow runs, and the actual state of the pull requests the cards point at.
///
/// The existing readers are reused; there is no second GitHub client, no second token and no
/// second source of truth. A permission or rate-limit answer is never hidden behind the cached
/// copy: only a lost connection falls back to it, and then the copy is marked as cached.
library;

import 'dart:convert';

import '../../data/actions/actions_models.dart';
import '../../data/actions/actions_repository.dart';
import '../../data/sync/inbox_store.dart';
import '../../data/sync/pull_request_reader.dart';
import '../../domain/inbox/inbox_builder.dart';
import '../../domain/inbox/inbox_error.dart';
import '../../domain/inbox/inbox_item.dart';
import '../../domain/inbox/inbox_source.dart';
import '../../domain/ops/task_card.dart';
import '../tasks/task_repository.dart';

/// What the screen shows at one moment.
class InboxSnapshot {
  const InboxSnapshot({
    required this.repository,
    required this.items,
    required this.fetchedAt,
    this.isCached = false,
    this.warning,
  });

  final String repository;
  final List<InboxItem> items;
  final DateTime fetchedAt;

  /// True when the items are the last ones that were read, shown because the network is down.
  final bool isCached;

  /// Why the last read failed, when it failed.
  final String? warning;

  bool get isEmpty => items.isEmpty;
}

/// The seam of the inbox screen: what the controller reads. The real reader is
/// [InboxRepository]; the tests use a fake, so no network is needed.
abstract class InboxReader {
  Future<InboxSnapshot> load(String repository, {bool forceRefresh = false});
}

class InboxRepository implements InboxReader {
  InboxRepository({
    required TaskRepository tasks,
    required ActionsRepository actions,
    required PullRequestReader pullRequests,
    required InboxStore store,
    InboxBuilder builder = const InboxBuilder(),
  })  : _tasks = tasks,
        _actions = actions,
        _pullRequests = pullRequests,
        _store = store,
        _builder = builder;

  final TaskRepository _tasks;
  final ActionsRepository _actions;
  final PullRequestReader _pullRequests;
  final InboxStore _store;
  final InboxBuilder _builder;

  static String cacheKey(String repository) =>
      'control_room.inbox.snapshot.v1.${repository.trim().toLowerCase()}';

  /// Reads the inbox. Without [forceRefresh] the last snapshot is returned when there is one;
  /// a manual refresh always asks the network.
  @override
  Future<InboxSnapshot> load(String repository, {bool forceRefresh = false}) async {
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
      await _writeCache(normalized, fresh);
      return fresh;
    } catch (error) {
      // Only a lost connection may hide behind the cached copy.
      if (!InboxErrorKind.of(error).isOffline) rethrow;
      final cached = await _readCache(normalized);
      if (cached != null) {
        return InboxSnapshot(
          repository: cached.repository,
          items: cached.items,
          fetchedAt: cached.fetchedAt,
          isCached: true,
          warning: error.toString(),
        );
      }
      rethrow;
    }
  }

  Future<InboxSnapshot> _fetch(String repository) async {
    final runs = await _actions.loadRuns(repository, forceRefresh: true);
    if (runs.warning != null) {
      // The CI reader fell back to its own cached copy: the network is not there.
      throw InboxApiError(InboxErrorKind.network, runs.warning!);
    }
    final tasks = await _tasks.load(repository, forceRefresh: true);
    if (tasks.warning != null) {
      throw _classifyWarning(tasks.warning!);
    }
    final pullRequests = await _pullRequests.read(repository);

    final doneTaskIds = <String>{};
    for (final card in tasks.cards) {
      if (card.state == TaskCardState.done || tasks.ledger[card.id] == TaskStatus.done) {
        doneTaskIds.add(card.id);
      }
    }

    final items = _builder.build(InboxFacts(
      repository: repository,
      defaultBranch: pullRequests.defaultBranch,
      cards: tasks.cards,
      ledger: tasks.ledger,
      doneTaskIds: doneTaskIds,
      runs: runs.runs.map(_toInboxRun).toList(),
      pullRequests: pullRequests.byNumber,
    ));

    return InboxSnapshot(
      repository: repository,
      items: items,
      fetchedAt: DateTime.now().toUtc(),
    );
  }

  /// The card reader keeps the text of the failure instead of throwing it. The inbox needs to
  /// know what really happened, so the text is read back into a kind.
  InboxApiError _classifyWarning(String warning) {
    if (warning.contains('FormatException')) {
      return InboxApiError(InboxErrorKind.malformed, warning);
    }
    if (InboxErrorKind.looksLikeMissingToken(warning)) {
      return InboxApiError(InboxErrorKind.noToken, warning);
    }
    final match = RegExp(r'GitHubApiException\((\d+)\)').firstMatch(warning);
    if (match == null) {
      return InboxApiError(InboxErrorKind.unknown, warning);
    }
    final status = int.tryParse(match.group(1) ?? '') ?? 0;
    final rateLimited = warning.toLowerCase().contains('rate limit');
    return InboxApiError(InboxErrorKind.fromStatus(status, rateLimited: rateLimited), warning);
  }

  InboxCiRun _toInboxRun(WorkflowRun run) => InboxCiRun(
        id: run.id,
        name: run.name,
        status: run.status.name,
        conclusion: run.conclusion.name,
        branch: run.headBranch,
        title: run.displayTitle ?? '',
        runNumber: run.runNumber == 0 ? null : run.runNumber,
        url: run.htmlUrl,
        updatedAt: run.updatedAt,
      );

  Future<InboxSnapshot?> _readCache(String repository) async {
    final raw = await _store.read(cacheKey(repository));
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final rawItems = decoded['items'];
      if (rawItems is! List) return null;
      final items = <InboxItem>[];
      for (final entry in rawItems) {
        final item = _itemFromJson(entry);
        if (item != null) items.add(item);
      }
      return InboxSnapshot(
        repository: repository,
        items: List<InboxItem>.unmodifiable(items),
        fetchedAt:
            DateTime.tryParse(decoded['fetched_at'] as String? ?? '') ?? DateTime.now().toUtc(),
        isCached: true,
      );
    } on FormatException {
      return null;
    }
  }

  InboxItem? _itemFromJson(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final id = raw['id'];
    final title = raw['title'];
    if (id is! String || title is! String) return null;
    final type = _firstOrNull(InboxItemType.values, (value) => value.name == raw['type']);
    final priority = _firstOrNull(InboxPriority.values, (value) => value.name == raw['priority']);
    final confidence =
        _firstOrNull(InboxConfidence.values, (value) => value.name == raw['confidence']);
    if (type == null || priority == null || confidence == null) return null;
    final facts = <InboxFact, String>{};
    final rawFacts = raw['facts'];
    if (rawFacts is Map<String, dynamic>) {
      for (final entry in rawFacts.entries) {
        for (final fact in InboxFact.values) {
          if (fact.name == entry.key && entry.value is String) {
            facts[fact] = entry.value as String;
          }
        }
      }
    }
    final link = raw['link'];
    return InboxItem(
      id: id,
      type: type,
      title: title,
      source: (raw['source'] ?? '').toString(),
      sourcePath: (raw['source_path'] ?? '').toString(),
      priority: priority,
      confidence: confidence,
      link: link is String ? Uri.tryParse(link) : null,
      occurredAt: DateTime.tryParse(raw['occurred_at'] as String? ?? ''),
      taskId: raw['task_id'] is String ? raw['task_id'] as String : null,
      facts: Map<InboxFact, String>.unmodifiable(facts),
    );
  }

  T? _firstOrNull<T>(Iterable<T> values, bool Function(T value) test) {
    for (final value in values) {
      if (test(value)) return value;
    }
    return null;
  }

  Future<void> _writeCache(String repository, InboxSnapshot snapshot) async {
    final payload = jsonEncode({
      'fetched_at': snapshot.fetchedAt.toIso8601String(),
      'items': snapshot.items
          .map((item) => {
                'id': item.id,
                'type': item.type.name,
                'title': item.title,
                'source': item.source,
                'source_path': item.sourcePath,
                'priority': item.priority.name,
                'confidence': item.confidence.name,
                'link': item.link?.toString(),
                'occurred_at': item.occurredAt?.toIso8601String(),
                'task_id': item.taskId,
                'facts': item.facts.map((key, value) => MapEntry(key.name, value)),
              })
          .toList(),
    });
    await _store.write(cacheKey(repository), payload);
  }
}
