import 'dart:convert';

import 'package:control_room/data/actions/actions_cache.dart';
import 'package:control_room/data/actions/actions_models.dart';
import 'package:control_room/data/actions/actions_repository.dart';
import 'package:control_room/data/github/github_client.dart';
import 'package:control_room/data/github/github_transport.dart';
import 'package:control_room/data/secure_token.dart';
import 'package:control_room/domain/github/github_errors.dart';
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

class _EmptyTokenStore implements GitHubTokenStore {
  @override
  Future<String?> readToken() async => null;

  @override
  Future<void> saveToken(String token) async {}

  @override
  Future<void> deleteToken() async {}
}

class _MemoryCache implements ActionsCache {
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

http.Response _runsResponse(List<Map<String, dynamic>> runs) =>
    _json(<String, dynamic>{'total_count': runs.length, 'workflow_runs': runs});

Map<String, dynamic> _run(int id, {String status = 'completed', String? conclusion}) {
  return <String, dynamic>{
    'id': id,
    'name': 'Build APK',
    'status': status,
    'conclusion': conclusion,
    'event': 'push',
    'head_branch': 'main',
    'head_sha': 'fc851ac8cd99df57237b17263cb63b20e38545dd',
    'run_number': id,
  };
}

void main() {
  group('ActionsRepository.loadRuns', () {
    test('reads the real workflow runs of the repository', () async {
      final transport = _PathTransport(<String, http.Response>{
        '/actions/runs': _runsResponse(<Map<String, dynamic>>[_run(1)]),
      });
      final client = GitHubClient(tokenStore: _TokenStore(), transport: transport);
      final repository =
          ActionsRepository(client: client, cache: _MemoryCache());

      final snapshot = await repository.loadRuns('example/control-room');

      expect(snapshot.repository, 'example/control-room');
      expect(snapshot.runs, hasLength(1));
      expect(snapshot.runs.single.id, 1);
      expect(snapshot.isCached, isFalse);
      expect(
        transport.paths.single,
        '/repos/example/control-room/actions/runs',
      );
    });

    test('an empty list stays empty and is not filled with placeholders', () async {
      final transport = _PathTransport(<String, http.Response>{
        '/actions/runs': _runsResponse(<Map<String, dynamic>>[]),
      });
      final client = GitHubClient(tokenStore: _TokenStore(), transport: transport);
      final repository =
          ActionsRepository(client: client, cache: _MemoryCache());

      final snapshot = await repository.loadRuns('example/control-room');

      expect(snapshot.runs, isEmpty);
      expect(snapshot.isCached, isFalse);
    });

    test('a malformed entry is skipped, the rest is kept', () async {
      final transport = _PathTransport(<String, http.Response>{
        '/actions/runs': _json(<String, dynamic>{
          'workflow_runs': <dynamic>[
            _run(1),
            <String, dynamic>{'id': 'not a number'},
            'garbage',
          ],
        }),
      });
      final client = GitHubClient(tokenStore: _TokenStore(), transport: transport);
      final repository =
          ActionsRepository(client: client, cache: _MemoryCache());

      final snapshot = await repository.loadRuns('example/control-room');

      expect(snapshot.runs, hasLength(1));
      expect(snapshot.runs.single.id, 1);
    });

    test('a repository that is not owner/name is refused before the network', () async {
      final transport = _PathTransport(<String, http.Response>{});
      final client = GitHubClient(tokenStore: _TokenStore(), transport: transport);
      final repository =
          ActionsRepository(client: client, cache: _MemoryCache());

      await expectLater(
        repository.loadRuns('https://github.com/example/control-room'),
        throwsFormatException,
      );
      expect(transport.paths, isEmpty);
    });

    test('401 reaches the caller as an unauthorized error', () async {
      final transport = _PathTransport(<String, http.Response>{
        '/actions/runs': http.Response('{"message":"Bad credentials"}', 401),
      });
      final client = GitHubClient(tokenStore: _TokenStore(), transport: transport);
      final repository =
          ActionsRepository(client: client, cache: _MemoryCache());

      await expectLater(
        repository.loadRuns('example/control-room'),
        throwsA(isA<GitHubApiException>()
            .having((e) => e.statusCode, 'status', 401)),
      );
    });

    test('403 reaches the caller as a permission error', () async {
      final transport = _PathTransport(<String, http.Response>{
        '/actions/runs': http.Response('{"message":"Forbidden"}', 403),
      });
      final client = GitHubClient(tokenStore: _TokenStore(), transport: transport);
      final repository =
          ActionsRepository(client: client, cache: _MemoryCache());

      await expectLater(
        repository.loadRuns('example/control-room'),
        throwsA(isA<GitHubApiException>()
            .having((e) => e.statusCode, 'status', 403)
            .having((e) => e.isRateLimit, 'rate limit', isFalse)),
      );
    });

    test('404 reaches the caller as a missing resource', () async {
      final transport = _PathTransport(<String, http.Response>{
        '/actions/runs': http.Response('{"message":"Not Found"}', 404),
      });
      final client = GitHubClient(tokenStore: _TokenStore(), transport: transport);
      final repository =
          ActionsRepository(client: client, cache: _MemoryCache());

      await expectLater(
        repository.loadRuns('example/control-room'),
        throwsA(isA<GitHubApiException>()
            .having((e) => e.statusCode, 'status', 404)),
      );
    });

    test('a rate limited answer reaches the caller as a rate limit', () async {
      final transport = _PathTransport(<String, http.Response>{
        '/actions/runs': http.Response(
          '{"message":"API rate limit exceeded"}',
          403,
          headers: <String, String>{
            'x-ratelimit-remaining': '0',
            'x-ratelimit-reset': '1900000000',
          },
        ),
      });
      final client = GitHubClient(tokenStore: _TokenStore(), transport: transport);
      final repository =
          ActionsRepository(client: client, cache: _MemoryCache());

      await expectLater(
        repository.loadRuns('example/control-room'),
        throwsA(isA<GitHubApiException>()
            .having((e) => e.isRateLimit, 'rate limit', isTrue)),
      );
    });

    test('a lost connection reaches the caller as a network error', () async {
      final client = GitHubClient(
        tokenStore: _TokenStore(),
        transport: _BrokenTransport(),
      );
      final repository =
          ActionsRepository(client: client, cache: _MemoryCache());

      await expectLater(
        repository.loadRuns('example/control-room'),
        throwsA(isA<GitHubApiException>()
            .having((e) => e.statusCode, 'status', 0)),
      );
    });

    test('the last successful read is kept for the offline case', () async {
      final cache = _MemoryCache();
      final online = _PathTransport(<String, http.Response>{
        '/actions/runs': _runsResponse(<Map<String, dynamic>>[_run(1)]),
      });
      final firstClient = GitHubClient(tokenStore: _TokenStore(), transport: online);
      final firstRepository =
          ActionsRepository(client: firstClient, cache: cache);
      await firstRepository.loadRuns('example/control-room');

      final offlineClient = GitHubClient(
        tokenStore: _TokenStore(),
        transport: _BrokenTransport(),
      );
      final offlineRepository =
          ActionsRepository(client: offlineClient, cache: cache);
      final fallback = await offlineRepository.loadRuns(
        'example/control-room',
        forceRefresh: true,
      );

      expect(fallback.isCached, isTrue);
      expect(fallback.runs, hasLength(1));
      expect(fallback.warning, isNotNull);
    });

    test('a malformed API response is not disguised as an offline cached success', () async {
      final cache = _MemoryCache();
      final online = _PathTransport(<String, http.Response>{
        '/actions/runs': _runsResponse(<Map<String, dynamic>>[_run(1)]),
      });
      await ActionsRepository(
        client: GitHubClient(tokenStore: _TokenStore(), transport: online),
        cache: cache,
      ).loadRuns('example/control-room');

      final malformed = _PathTransport(<String, http.Response>{
        '/actions/runs': _json(<String, dynamic>{'unexpected': true}),
      });
      final repository = ActionsRepository(
        client: GitHubClient(tokenStore: _TokenStore(), transport: malformed),
        cache: cache,
      );

      await expectLater(
        repository.loadRuns('example/control-room', forceRefresh: true),
        throwsFormatException,
      );
    });

    test('a missing token is not treated as an offline cache fallback', () async {
      final cache = _MemoryCache();
      final online = _PathTransport(<String, http.Response>{
        '/actions/runs': _runsResponse(<Map<String, dynamic>>[_run(1)]),
      });
      await ActionsRepository(
        client: GitHubClient(tokenStore: _TokenStore(), transport: online),
        cache: cache,
      ).loadRuns('example/control-room');

      final repository = ActionsRepository(
        client: GitHubClient(tokenStore: _EmptyTokenStore(), transport: _BrokenTransport()),
        cache: cache,
      );

      await expectLater(
        repository.loadRuns('example/control-room', forceRefresh: true),
        throwsA(isA<GitHubApiException>()
            .having((e) => e.statusCode, 'status', 0)
            .having((e) => e.message, 'message', startsWith('Add a GitHub token'))),
      );
    });

    test('a 401 is never hidden behind an old copy', () async {
      final cache = _MemoryCache();
      final online = _PathTransport(<String, http.Response>{
        '/actions/runs': _runsResponse(<Map<String, dynamic>>[_run(1)]),
      });
      final firstClient = GitHubClient(tokenStore: _TokenStore(), transport: online);
      await ActionsRepository(client: firstClient, cache: cache)
          .loadRuns('example/control-room');

      final denied = _PathTransport(<String, http.Response>{
        '/actions/runs': http.Response('{"message":"Bad credentials"}', 401),
      });
      final deniedClient = GitHubClient(tokenStore: _TokenStore(), transport: denied);
      final repository =
          ActionsRepository(client: deniedClient, cache: cache);

      await expectLater(
        repository.loadRuns('example/control-room', forceRefresh: true),
        throwsA(isA<GitHubApiException>()
            .having((e) => e.statusCode, 'status', 401)),
      );
    });
  });

  group('ActionsRepository details', () {
    test('reads the jobs of the run that was opened', () async {
      final transport = _PathTransport(<String, http.Response>{
        '/jobs': _json(<String, dynamic>{
          'jobs': <dynamic>[
            <String, dynamic>{
              'id': 7,
              'name': 'build',
              'status': 'completed',
              'conclusion': 'success',
            },
          ],
        }),
      });
      final client = GitHubClient(tokenStore: _TokenStore(), transport: transport);
      final repository =
          ActionsRepository(client: client, cache: _MemoryCache());

      final jobs = await repository.loadJobs('example/control-room', 4242);

      expect(jobs, hasLength(1));
      expect(jobs.single.name, 'build');
      expect(jobs.single.conclusion, RunConclusion.success);
      expect(
        transport.paths.single,
        '/repos/example/control-room/actions/runs/4242/jobs',
      );
    });

    test('reads the artifacts of the run that was opened', () async {
      final transport = _PathTransport(<String, http.Response>{
        '/artifacts': _json(<String, dynamic>{
          'artifacts': <dynamic>[
            <String, dynamic>{
              'id': 99,
              'name': 'app-release.apk',
              'size_in_bytes': 10,
              'expired': false,
              'workflow_run': <String, dynamic>{'id': 4242},
            },
          ],
        }),
      });
      final client = GitHubClient(tokenStore: _TokenStore(), transport: transport);
      final repository =
          ActionsRepository(client: client, cache: _MemoryCache());

      final artifacts =
          await repository.loadArtifacts('example/control-room', 4242);

      expect(artifacts, hasLength(1));
      expect(artifacts.single.name, 'app-release.apk');
      expect(
        transport.paths.single,
        '/repos/example/control-room/actions/runs/4242/artifacts',
      );
    });

    test('an artifact of another run is never shown here', () async {
      final transport = _PathTransport(<String, http.Response>{
        '/artifacts': _json(<String, dynamic>{
          'artifacts': <dynamic>[
            <String, dynamic>{
              'id': 99,
              'name': 'other-run.apk',
              'size_in_bytes': 10,
              'expired': false,
              'workflow_run': <String, dynamic>{'id': 1111},
            },
            <String, dynamic>{
              'id': 100,
              'name': 'this-run.apk',
              'size_in_bytes': 20,
              'expired': false,
              'workflow_run': <String, dynamic>{'id': 4242},
            },
          ],
        }),
      });
      final client = GitHubClient(tokenStore: _TokenStore(), transport: transport);
      final repository =
          ActionsRepository(client: client, cache: _MemoryCache());

      final artifacts =
          await repository.loadArtifacts('example/control-room', 4242);

      expect(artifacts, hasLength(1));
      expect(artifacts.single.name, 'this-run.apk');
    });

    test('an answer without the expected list is a format error', () async {
      final transport = _PathTransport(<String, http.Response>{
        '/jobs': _json(<String, dynamic>{'message': 'nope'}),
      });
      final client = GitHubClient(tokenStore: _TokenStore(), transport: transport);
      final repository =
          ActionsRepository(client: client, cache: _MemoryCache());

      await expectLater(
        repository.loadJobs('example/control-room', 4242),
        throwsFormatException,
      );
    });
  });
}
