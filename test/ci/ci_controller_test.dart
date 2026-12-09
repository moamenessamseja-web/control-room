import 'dart:convert';

import 'package:control_room/data/actions/actions_cache.dart';
import 'package:control_room/data/actions/actions_models.dart';
import 'package:control_room/data/actions/actions_repository.dart';
import 'package:control_room/data/actions/artifact_downloader.dart';
import 'package:control_room/data/actions/artifact_http_client.dart';
import 'package:control_room/data/github/github_client.dart';
import 'package:control_room/data/github/github_transport.dart';
import 'package:control_room/data/secure_token.dart';
import 'package:control_room/domain/github/github_errors.dart';
import 'package:control_room/features/ci/ci_controller.dart';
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

class _MemoryCache implements ActionsCache {
  final Map<String, String> values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }
}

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

class _FakeArtifactHttp implements ArtifactHttpClient {
  @override
  Future<ArtifactHttpResponse> get(
    Uri uri, {
    Map<String, String> headers = const <String, String>{},
  }) async {
    throw StateError('no network');
  }

  @override
  void close() {}
}

class _FakeFileStore implements LocalFileStore {
  int _lastLength = 0;

  @override
  Future<String> save(String fileName, List<int> bytes) async {
    _lastLength = bytes.length;
    return '/tmp/$fileName';
  }

  @override
  Future<bool> share(String path) async => false;

  @override
  Future<int?> lengthOf(String path) async => _lastLength;
}

http.Response _json(Object value) => http.Response(jsonEncode(value), 200);

Map<String, dynamic> _runJson(int id) => <String, dynamic>{
      'id': id,
      'name': 'Build APK',
      'status': 'completed',
      'conclusion': 'success',
      'event': 'push',
      'head_branch': 'main',
      'head_sha': 'fc851ac8cd99df57237b17263cb63b20e38545dd',
      'run_number': id,
    };

CiController _controller({
  required ActionsRepository repository,
  required ActionsCache cache,
  required DateTime Function() clock,
  String? repositoryName = 'example/control-room',
}) {
  return CiController(
    repository: repository,
    cache: cache,
    downloader: ArtifactDownloader(
      tokenStore: _TokenStore(),
      http: _FakeArtifactHttp(),
      files: _FakeFileStore(),
    ),
    repositoryName: () => repositoryName,
    clock: clock,
  );
}

void main() {
  group('CiController refresh', () {
    test('reads the runs the first time the screen is opened', () async {
      final transport = _PathTransport(<String, http.Response>{
        '/actions/runs': _json(<String, dynamic>{
          'workflow_runs': <dynamic>[_runJson(1)],
        }),
      });
      final cache = _MemoryCache();
      var now = DateTime.utc(2026, 12, 9, 10);
      final controller = _controller(
        repository: ActionsRepository(
          client: GitHubClient(tokenStore: _TokenStore(), transport: transport),
          cache: cache,
        ),
        cache: cache,
        clock: () => now,
      );

      await controller.load();

      expect(controller.error, CiErrorKind.none);
      expect(controller.hasRuns, isTrue);
      expect(controller.snapshot!.runs, hasLength(1));
      expect(controller.isLoading, isFalse);
      expect(transport.paths, hasLength(1));
    });

    test('does not read the list again inside the refresh window', () async {
      final transport = _PathTransport(<String, http.Response>{
        '/actions/runs': _json(<String, dynamic>{
          'workflow_runs': <dynamic>[_runJson(1)],
        }),
      });
      final cache = _MemoryCache();
      var now = DateTime.utc(2026, 12, 9, 10);
      final controller = _controller(
        repository: ActionsRepository(
          client: GitHubClient(tokenStore: _TokenStore(), transport: transport),
          cache: cache,
        ),
        cache: cache,
        clock: () => now,
      );

      await controller.load();
      now = now.add(const Duration(seconds: 10));
      await controller.load();

      expect(transport.paths, hasLength(1));
    });

    test('a new screen hydrates the recent cached snapshot without a network request', () async {
      final transport = _PathTransport(<String, http.Response>{
        '/actions/runs': _json(<String, dynamic>{
          'workflow_runs': <dynamic>[_runJson(1)],
        }),
      });
      final cache = _MemoryCache();
      var now = DateTime.utc(2026, 12, 9, 10);
      final first = _controller(
        repository: ActionsRepository(
          client: GitHubClient(tokenStore: _TokenStore(), transport: transport),
          cache: cache,
        ),
        cache: cache,
        clock: () => now,
      );
      await first.load();

      now = now.add(const Duration(seconds: 10));
      final reopened = _controller(
        repository: ActionsRepository(
          client: GitHubClient(tokenStore: _TokenStore(), transport: transport),
          cache: cache,
        ),
        cache: cache,
        clock: () => now,
      );
      await reopened.load();

      expect(transport.paths, hasLength(1));
      expect(reopened.hasRuns, isTrue);
      expect(reopened.snapshot!.runs.single.id, 1);
      expect(reopened.snapshot!.isCached, isTrue);
    });

    test('reads the list again once the window has passed', () async {
      final transport = _PathTransport(<String, http.Response>{
        '/actions/runs': _json(<String, dynamic>{
          'workflow_runs': <dynamic>[_runJson(1)],
        }),
      });
      final cache = _MemoryCache();
      var now = DateTime.utc(2026, 12, 9, 10);
      final controller = _controller(
        repository: ActionsRepository(
          client: GitHubClient(tokenStore: _TokenStore(), transport: transport),
          cache: cache,
        ),
        cache: cache,
        clock: () => now,
      );

      await controller.load();
      now = now.add(const Duration(seconds: 31));
      await controller.load();

      expect(transport.paths, hasLength(2));
    });

    test('a manual refresh always asks the network', () async {
      final transport = _PathTransport(<String, http.Response>{
        '/actions/runs': _json(<String, dynamic>{
          'workflow_runs': <dynamic>[_runJson(1)],
        }),
      });
      final cache = _MemoryCache();
      var now = DateTime.utc(2026, 12, 9, 10);
      final controller = _controller(
        repository: ActionsRepository(
          client: GitHubClient(tokenStore: _TokenStore(), transport: transport),
          cache: cache,
        ),
        cache: cache,
        clock: () => now,
      );

      await controller.load();
      now = now.add(const Duration(seconds: 5));
      await controller.load(manual: true);

      expect(transport.paths, hasLength(2));
    });

    test('the refresh window is thirty seconds', () {
      expect(CiController.refreshWindow, const Duration(seconds: 30));
    });
  });

  group('CiController errors', () {
    test('an unauthorized answer becomes the unauthorized kind', () async {
      final transport = _PathTransport(<String, http.Response>{
        '/actions/runs': http.Response('{"message":"Bad credentials"}', 401),
      });
      final cache = _MemoryCache();
      final controller = _controller(
        repository: ActionsRepository(
          client: GitHubClient(tokenStore: _TokenStore(), transport: transport),
          cache: cache,
        ),
        cache: cache,
        clock: () => DateTime.utc(2026, 12, 9, 10),
      );

      await controller.load();

      expect(controller.error, CiErrorKind.unauthorized);
      expect(controller.hasRuns, isFalse);
    });

    test('without a repository it asks for one instead of guessing', () async {
      final transport = _PathTransport(<String, http.Response>{});
      final cache = _MemoryCache();
      final controller = _controller(
        repository: ActionsRepository(
          client: GitHubClient(tokenStore: _TokenStore(), transport: transport),
          cache: cache,
        ),
        cache: cache,
        clock: () => DateTime.utc(2026, 12, 9, 10),
        repositoryName: null,
      );

      await controller.load();

      expect(controller.error, CiErrorKind.noRepository);
      expect(transport.paths, isEmpty);
    });

    test('an empty list is reported as an empty list', () async {
      final transport = _PathTransport(<String, http.Response>{
        '/actions/runs': _json(<String, dynamic>{'workflow_runs': <dynamic>[]}),
      });
      final cache = _MemoryCache();
      final controller = _controller(
        repository: ActionsRepository(
          client: GitHubClient(tokenStore: _TokenStore(), transport: transport),
          cache: cache,
        ),
        cache: cache,
        clock: () => DateTime.utc(2026, 12, 9, 10),
      );

      await controller.load();

      expect(controller.error, CiErrorKind.none);
      expect(controller.hasRuns, isFalse);
      expect(controller.snapshot, isNotNull);
    });
  });

  group('CiController details', () {
    test('the jobs and the artifacts are read only when a run is opened',
        () async {
      final transport = _PathTransport(<String, http.Response>{
        '/actions/runs': _json(<String, dynamic>{
          'workflow_runs': <dynamic>[_runJson(1)],
        }),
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
        '/artifacts': _json(<String, dynamic>{
          'artifacts': <dynamic>[
            <String, dynamic>{
              'id': 99,
              'name': 'app-release.apk',
              'size_in_bytes': 10,
              'expired': false,
              'workflow_run': <String, dynamic>{'id': 1},
            },
          ],
        }),
      });
      final cache = _MemoryCache();
      final controller = _controller(
        repository: ActionsRepository(
          client: GitHubClient(tokenStore: _TokenStore(), transport: transport),
          cache: cache,
        ),
        cache: cache,
        clock: () => DateTime.utc(2026, 12, 9, 10),
      );

      await controller.load();
      expect(transport.paths, hasLength(1));
      expect(controller.jobs, isEmpty);
      expect(controller.artifacts, isEmpty);

      final run = controller.snapshot!.runs.single;
      await controller.selectRun(run);

      expect(controller.openRun, isNotNull);
      expect(controller.jobs, hasLength(1));
      expect(controller.artifacts, hasLength(1));
      expect(controller.artifacts.single.name, 'app-release.apk');
      expect(controller.detailsError, CiErrorKind.none);
      expect(transport.paths, hasLength(3));
    });

    test('opening the same run twice does not read it again', () async {
      final transport = _PathTransport(<String, http.Response>{
        '/actions/runs': _json(<String, dynamic>{
          'workflow_runs': <dynamic>[_runJson(1)],
        }),
        '/jobs': _json(<String, dynamic>{'jobs': <dynamic>[]}),
        '/artifacts': _json(<String, dynamic>{'artifacts': <dynamic>[]}),
      });
      final cache = _MemoryCache();
      final controller = _controller(
        repository: ActionsRepository(
          client: GitHubClient(tokenStore: _TokenStore(), transport: transport),
          cache: cache,
        ),
        cache: cache,
        clock: () => DateTime.utc(2026, 12, 9, 10),
      );

      await controller.load();
      final run = controller.snapshot!.runs.single;
      await controller.selectRun(run);
      await controller.selectRun(run);

      expect(transport.paths, hasLength(3));
    });

    test('closing the run clears the details', () async {
      final transport = _PathTransport(<String, http.Response>{
        '/actions/runs': _json(<String, dynamic>{
          'workflow_runs': <dynamic>[_runJson(1)],
        }),
        '/jobs': _json(<String, dynamic>{'jobs': <dynamic>[]}),
        '/artifacts': _json(<String, dynamic>{'artifacts': <dynamic>[]}),
      });
      final cache = _MemoryCache();
      final controller = _controller(
        repository: ActionsRepository(
          client: GitHubClient(tokenStore: _TokenStore(), transport: transport),
          cache: cache,
        ),
        cache: cache,
        clock: () => DateTime.utc(2026, 12, 9, 10),
      );

      await controller.load();
      await controller.selectRun(controller.snapshot!.runs.single);
      controller.closeRun();

      expect(controller.openRun, isNull);
      expect(controller.jobs, isEmpty);
      expect(controller.artifacts, isEmpty);
    });
  });

  group('CiController download', () {
    test('a failed download keeps the honest reason', () async {
      final transport = _PathTransport(<String, http.Response>{
        '/actions/runs': _json(<String, dynamic>{
          'workflow_runs': <dynamic>[_runJson(1)],
        }),
      });
      final cache = _MemoryCache();
      final controller = _controller(
        repository: ActionsRepository(
          client: GitHubClient(tokenStore: _TokenStore(), transport: transport),
          cache: cache,
        ),
        cache: cache,
        clock: () => DateTime.utc(2026, 12, 9, 10),
      );

      await controller.load();
      await controller.downloadArtifact(
        const RunArtifact(
          id: 99,
          name: 'old.apk',
          sizeInBytes: 10,
          expired: true,
        ),
      );

      expect(controller.downloadOutcome, isNotNull);
      expect(controller.downloadOutcome!.success, isFalse);
      expect(controller.downloadOutcome!.failure, 'expired');
      expect(controller.isDownloading, isFalse);

      controller.clearDownloadOutcome();
      expect(controller.downloadOutcome, isNull);
    });
  });

  group('CiErrorKind', () {
    test('maps the GitHub answers to the kinds the screen shows', () {
      expect(CiErrorKind.of(const GitHubApiException(
        statusCode: 0,
        message: 'offline',
      )), CiErrorKind.network);
      expect(CiErrorKind.of(const GitHubApiException(
        statusCode: 0,
        message: 'Add a GitHub token before connecting.',
      )), CiErrorKind.noToken);
      expect(CiErrorKind.of(const GitHubApiException(
        statusCode: 401,
        message: 'bad token',
      )), CiErrorKind.unauthorized);
      expect(CiErrorKind.of(const GitHubApiException(
        statusCode: 403,
        message: 'denied',
      )), CiErrorKind.forbidden);
      expect(CiErrorKind.of(const GitHubApiException(
        statusCode: 403,
        message: 'rate limit',
        isRateLimit: true,
      )), CiErrorKind.rateLimited);
      expect(CiErrorKind.of(const GitHubApiException(
        statusCode: 404,
        message: 'missing',
      )), CiErrorKind.notFound);
      expect(CiErrorKind.of(const GitHubApiException(
        statusCode: 429,
        message: 'slow down',
      )), CiErrorKind.rateLimited);
      expect(CiErrorKind.of(const FormatException('broken')), CiErrorKind.format);
      expect(CiErrorKind.of(StateError('other')), CiErrorKind.unknown);
    });
  });
}
