import 'dart:convert';

import 'package:control_room/data/github/github_client.dart';
import 'package:control_room/data/github/github_transport.dart';
import 'package:control_room/data/secure_token.dart';
import 'package:control_room/features/activity/activity_models.dart';
import 'package:control_room/features/activity/activity_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

class _TokenStore implements GitHubTokenStore {
  @override
  Future<String?> readToken() async => 'test-token';
  @override
  Future<void> saveToken(String value) async {}
  @override
  Future<void> deleteToken() async {}
}

class _RouteTransport implements GitHubTransport {
  _RouteTransport(this.ledger, {this.failures});

  final String ledger;
  final String? failures;
  final List<Uri> uris = <Uri>[];

  @override
  Future<http.Response> send({
    required String method,
    required Uri uri,
    required Map<String, String> headers,
    Object? body,
  }) async {
    uris.add(uri);
    if (uri.path == '/repos/owner/repo') {
      return http.Response('{"default_branch":"develop"}', 200);
    }
    if (uri.path.endsWith('/contents/.ops/LEDGER.md')) {
      return _contents(ledger);
    }
    if (uri.path.endsWith('/contents/.ops/SEAT_FAILURES.log')) {
      if (failures == null) return http.Response('{"message":"Not Found"}', 404);
      return _contents(failures!);
    }
    return http.Response('{"message":"Not Found"}', 404);
  }

  http.Response _contents(String value) => http.Response(
        jsonEncode({'content': base64Encode(utf8.encode(value))}),
        200,
      );

  @override
  void close() {}
}

void main() {
  test('reads the ledger from ops-ledger and treats a missing failure log as optional', () async {
    const ledger = '''
# LEDGER
## READY - next task to run
| Task | Title | Seat | Lane | Depends on |
|---|---|---|---|---|
| T-07 | Repositories and activity | any | lib/features/repos | T-02, T-03 |
## DONE
| Task | Title | PR | CI | Evidence |
|---|---|---|---|---|
| T-06 | Inbox | 13 | green | CI passed |
''';
    final transport = _RouteTransport(ledger);
    final client = GitHubClient(tokenStore: _TokenStore(), transport: transport);

    final snapshot = await ActivityRepository(client: client).load('owner/repo');

    expect(snapshot.defaultBranch, 'develop');
    expect(snapshot.seatFailureLogFound, isFalse);
    expect(snapshot.events, hasLength(2));
    expect(snapshot.events.first.taskId, 'T-07');
    expect(snapshot.events.first.status, 'READY');
    expect(snapshot.events.first.seat, 'any');
    expect(snapshot.events.last.result, contains('ci: green'));
    final ledgerRequest = transport.uris.firstWhere(
      (uri) => uri.path.endsWith('/contents/.ops/LEDGER.md'),
    );
    final failureRequest = transport.uris.firstWhere(
      (uri) => uri.path.endsWith('/contents/.ops/SEAT_FAILURES.log'),
    );
    expect(ledgerRequest.queryParameters['ref'], 'ops-ledger');
    expect(failureRequest.queryParameters['ref'], 'develop');
    client.close();
  });

  test('parses seat failure identity, date, task, seat and reason from source text', () async {
    const ledger = '''
## READY
| Task | Title | Seat | Lane | Depends on |
|---|---|---|---|---|
''';
    const failures = '''
# comments are ignored
2026-12-10T10:20:00Z seat=seatB task=T-07 reason=timeout
''';
    final client = GitHubClient(
      tokenStore: _TokenStore(),
      transport: _RouteTransport(ledger, failures: failures),
    );

    final snapshot = await ActivityRepository(client: client).load('owner/repo');
    final event = snapshot.events.single;

    expect(event.kind, ActivityEventKind.seatFailure);
    expect(event.taskId, 'T-07');
    expect(event.seat, 'seatB');
    expect(event.dateLabel, '2026-12-10T10:20:00Z');
    expect(event.status, 'timeout');
    client.close();
  });
}
