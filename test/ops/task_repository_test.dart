import 'dart:convert';

import 'package:control_room/data/github/github_client.dart';
import 'package:control_room/data/github/github_transport.dart';
import 'package:control_room/data/secure_token.dart';
import 'package:control_room/domain/ops/task_card.dart';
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

class _MemoryTaskCache implements TaskCache {
  final Map<String, String> values = {};
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }
}

class _QueueTransport implements GitHubTransport {
  _QueueTransport(this.responses);
  final List<http.Response> responses;
  int calls = 0;
  @override
  Future<http.Response> send({
    required String method,
    required Uri uri,
    required Map<String, String> headers,
    Object? body,
  }) async {
    if (calls >= responses.length) {
      throw StateError('No fake response remains');
    }
    return responses[calls++];
  }
  @override
  void close() {}
}

http.Response _json(Object value) => http.Response(jsonEncode(value), 200);

void main() {
  const card = '''---
id: T-01
title: Foundation task
state: done
seat: seatA
depends_on: []
lane:
  - lib/app.dart
frozen: []
pr: "2"
ci: green
evidence: build passed
resume_hint: next task
updated: 2026-12-09
---

## Acceptance
- Navigation works
''';

  test('loads real GitHub task-card content and the ops-ledger branch', () async {
    final transport = _QueueTransport([
      _json({'default_branch': 'main'}),
      _json({
        'tree': [
          {'type': 'blob', 'path': '.ops/tasks/T-01.md'},
          {'type': 'blob', 'path': 'README.md'},
        ],
      }),
      _json({
        'content': base64Encode(utf8.encode(card)),
        'encoding': 'base64',
      }),
      _json({
        'content': base64Encode(utf8.encode('''
## DONE
| Task | Title |
|---|---|
| T-01 | Foundation |
''')),
        'encoding': 'base64',
      }),
    ]);
    final client = GitHubClient(tokenStore: _TokenStore(), transport: transport);
    final cache = _MemoryTaskCache();
    final repository = TaskRepository(client: client, cache: cache);

    final result = await repository.load('example/control-room', forceRefresh: true);

    expect(result.cards, hasLength(1));
    expect(result.cards.single.id, 'T-01');
    expect(result.cards.single.body, contains('## Acceptance'));
    expect(result.ledger['T-01'], TaskStatus.done);
    expect(result.isCached, isFalse);
    expect(transport.calls, 4);
  });

  test('uses last saved snapshot when a forced refresh fails', () async {
    final cache = _MemoryTaskCache();
    final goodTransport = _QueueTransport([
      _json({'default_branch': 'main'}),
      _json({
        'tree': [
          {'type': 'blob', 'path': '.ops/tasks/T-01.md'},
        ],
      }),
      _json({
        'content': base64Encode(utf8.encode(card)),
        'encoding': 'base64',
      }),
      http.Response('not found', 404),
    ]);
    final firstClient = GitHubClient(tokenStore: _TokenStore(), transport: goodTransport);
    final firstRepository = TaskRepository(client: firstClient, cache: cache);
    final saved = await firstRepository.load('example/control-room', forceRefresh: true);
    expect(saved.cards, hasLength(1));

    final offlineClient = GitHubClient(
      tokenStore: _TokenStore(),
      transport: _QueueTransport([]),
    );
    final offlineRepository = TaskRepository(client: offlineClient, cache: cache);
    final fallback = await offlineRepository.load(
      'example/control-room',
      forceRefresh: true,
    );

    expect(fallback.isCached, isTrue);
    expect(fallback.cards.single.id, 'T-01');
    expect(fallback.warning, isNotNull);
  });

  test('rejects repository identifiers outside owner/name form', () async {
    final client = GitHubClient(
      tokenStore: _TokenStore(),
      transport: _QueueTransport([]),
    );
    final repository = TaskRepository(client: client, cache: _MemoryTaskCache());
    await expectLater(
      repository.load('https://github.com/example/repo'),
      throwsFormatException,
    );
  });
}
