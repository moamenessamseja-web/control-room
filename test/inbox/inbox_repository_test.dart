import 'dart:convert';

import 'package:control_room/data/actions/actions_cache.dart';
import 'package:control_room/data/actions/actions_repository.dart';
import 'package:control_room/data/github/github_client.dart';
import 'package:control_room/data/github/github_transport.dart';
import 'package:control_room/data/secure_token.dart';
import 'package:control_room/data/sync/inbox_store.dart';
import 'package:control_room/data/sync/pull_request_reader.dart';
import 'package:control_room/domain/github/github_errors.dart';
import 'package:control_room/domain/inbox/inbox_item.dart';
import 'package:control_room/features/inbox/inbox_repository.dart';
import 'package:control_room/features/tasks/task_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

class _TokenStore implements GitHubTokenStore {
  @override
  Future<String?> readToken() async => 'test-token';

  @override
  Future<void> saveToken(String token) async {}

  @override
  Future<void> deleteToken() async {}
}

class _MemoryActionsCache implements ActionsCache {
  final Map<String, String> values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }
}

class _MemoryTaskCache implements TaskCache {
  final Map<String, String> values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }
}

class _MemoryStore implements InboxStore {
  final Map<String, String> values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }
}

/// Answers by the path of the request, so one test can describe a whole screen.
class _PathTransport implements GitHubTransport {
  _PathTransport(this.answers);

  final Map<String, http.Response> answers;
  final List<String> paths = <String>[];

  @override
  Future<http.Response> send({
    required String method,
    required Uri uri,
    required Map<String, String> headers,
    Object? body,
  }) async {
    paths.add(uri.path);
    for (final entry in answers.entries) {
      if (uri.path.endsWith(entry.key)) return entry.value;
    }
    return http.Response('{}', 404);
  }

  @override
  void close() {}
}

class _BrokenTransport implements GitHubTransport {
  @override
  Future<http.Response> send({
    required String method,
    required Uri uri,
    required Map<String, String> headers,
    Object? body,
  }) async {
    throw StateError('no network');
  }

  @override
  void close() {}
}

http.Response _json(Object value) => http.Response(jsonEncode(value), 200);

String _base64(String text) => base64.encode(utf8.encode(text));

const _doneCard = '''
---
id: T-05
title: The CI screen
phase: v1-ci
depends_on: [T-02]
seat: seatB
lane:
  - lib/features/ci
frozen: []
state: done
pr: "9"
head_sha: "abc123"
ci: green
evidence: build passed
resume_hint: ""
updated: 2026-12-09
---

## Acceptance
- The screen works.
''';

const _readyCard = '''
---
id: T-06
title: The inbox
phase: v1-inbox
depends_on: [T-05]
seat: ""
lane:
  - lib/features/inbox
frozen: []
state: todo
pr: ""
head_sha: ""
ci: ""
evidence: ""
resume_hint: ""
updated: 2026-12-10
---

## Acceptance
- The inbox works.
''';

const _ledger = '''
# LEDGER - execution order

## READY - next task to run

| Task | Title |
|---|---|
| T-06 | The inbox |

## DONE

| Task | Title |
|---|---|
| T-05 | The CI screen |
''';

Map<String, http.Response> _answers({bool merged = true}) {
  return <String, http.Response>{
    '/repos/owner/repo': _json(<String, dynamic>{'default_branch': 'main'}),
    '/repos/owner/repo/git/trees/main': _json(<String, dynamic>{
          'tree': <Map<String, dynamic>>[
            <String, dynamic>{'type': 'blob', 'path': '.ops/tasks/T-05.md'},
            <String, dynamic>{'type': 'blob', 'path': '.ops/tasks/T-06.md'},
          ],
        }),
    '/repos/owner/repo/contents/.ops/tasks/T-05.md':
        _json(<String, dynamic>{'content': _base64(_doneCard)}),
    '/repos/owner/repo/contents/.ops/tasks/T-06.md':
        _json(<String, dynamic>{'content': _base64(_readyCard)}),
    '/repos/owner/repo/contents/.ops/LEDGER.md':
        _json(<String, dynamic>{'content': _base64(_ledger)}),
    '/repos/owner/repo/actions/runs': _json(<String, dynamic>{
          'workflow_runs': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 42,
              'name': 'Build APK',
              'head_sha': 'abc123',
              'status': 'completed',
              'conclusion': 'failure',
              'event': 'pull_request',
              'head_branch': 'agent/seatA/T-06',
              'run_number': 7,
              'display_title': 'feat(T-06): the inbox',
              'html_url': 'https://github.com/owner/repo/actions/runs/42',
              'updated_at': '2026-12-10T09:00:00Z',
            },
          ],
        }),
    '/graphql': _json(<String, dynamic>{
          'data': <String, dynamic>{
            'repository': <String, dynamic>{
              'defaultBranchRef': <String, dynamic>{'name': 'main'},
              'pullRequests': <String, dynamic>{
                'nodes': <Map<String, dynamic>>[
                  <String, dynamic>{
                    'number': 9,
                    'state': 'CLOSED',
                    'mergedAt': merged ? '2026-12-09T10:00:00Z' : null,
                    'isDraft': false,
                    'title': 'feat(T-05): the CI screen',
                    'url': 'https://github.com/owner/repo/pull/9',
                    'updatedAt': '2026-12-09T10:00:00Z',
                    'author': <String, dynamic>{'login': 'seatB'},
                    'baseRefName': 'main',
                    'headRefName': 'agent/seatB/T-05',
                  },
                ],
              },
            },
          },
        }),
  };
}

InboxRepository _repository(GitHubTransport transport, {InboxStore? store}) {
  final client = GitHubClient(tokenStore: _TokenStore(), transport: transport);
  return InboxRepository(
    tasks: TaskRepository(client: client, cache: _MemoryTaskCache()),
    actions: ActionsRepository(client: client, cache: _MemoryActionsCache()),
    pullRequests: PullRequestReader(client: client),
    store: store ?? _MemoryStore(),
  );
}

void main() {
  test('the inbox is built from the real cards, runs and pull request states', () async {
    final transport = _PathTransport(_answers());
    final snapshot = await _repository(transport).load('owner/repo');

    expect(snapshot.isCached, isFalse);
    expect(snapshot.items.map((item) => item.type).toList(), <InboxItemType>[
      InboxItemType.ciFailure,
      InboxItemType.unassignedCard,
    ]);

    final failure = snapshot.items.first;
    expect(failure.id, 'ci:42');
    expect(failure.priority, InboxPriority.critical);
    expect(failure.confidence, InboxConfidence.confirmed);
    expect(failure.link.toString(), 'https://github.com/owner/repo/actions/runs/42');

    final card = snapshot.items.last;
    expect(card.id, 'card:T-06@2026-12-10:ready');
    expect(card.link.toString(),
        'https://github.com/owner/repo/blob/main/.ops/tasks/T-06.md');
  });

  test('a merged pull request is not an item, even when the card says done', () async {
    final transport = _PathTransport(_answers(merged: true));
    final snapshot = await _repository(transport).load('owner/repo');
    expect(
      snapshot.items.where((item) => item.type == InboxItemType.ownerDecision),
      isEmpty,
    );
  });

  test('the pull requests are read with one query', () async {
    final transport = _PathTransport(_answers());
    await _repository(transport).load('owner/repo');
    expect(transport.paths.where((path) => path == '/graphql'), hasLength(1));
  });

  test('a lost connection falls back to the last snapshot and says so', () async {
    final store = _MemoryStore();
    await _repository(_PathTransport(_answers()), store: store).load('owner/repo');

    final offline = await _repository(_BrokenTransport(), store: store)
        .load('owner/repo', forceRefresh: true);

    expect(offline.isCached, isTrue);
    expect(offline.warning, isNotNull);
    expect(offline.items, isNotEmpty);
  });

  test('a permission failure is never hidden behind the cached snapshot', () async {
    final store = _MemoryStore();
    await _repository(_PathTransport(_answers()), store: store).load('owner/repo');

    final refused = _PathTransport(<String, http.Response>{
      '/repos/owner/repo': http.Response('{"message":"Bad credentials"}', 401),
    });

    await expectLater(
      _repository(refused, store: store).load('owner/repo', forceRefresh: true),
      throwsA(isA<GitHubApiException>()),
    );
  });

  test('a broken answer is reported instead of being turned into items', () async {
    final transport = _PathTransport(<String, http.Response>{
      '/repos/owner/repo': http.Response('not json at all', 200),
    });
    await expectLater(
      _repository(transport).load('owner/repo'),
      throwsA(isA<GitHubApiException>()),
    );
  });

  test('the snapshot is cached and read again without the network', () async {
    final store = _MemoryStore();
    await _repository(_PathTransport(_answers()), store: store).load('owner/repo');

    final offline = await _repository(_BrokenTransport(), store: store).load('owner/repo');
    expect(offline.isCached, isTrue);
    expect(offline.items, hasLength(2));
  });
}
