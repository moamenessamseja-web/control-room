import 'package:control_room/data/actions/actions_models.dart';
import 'package:control_room/data/actions/artifact_downloader.dart';
import 'package:control_room/data/actions/artifact_http_client.dart';
import 'package:control_room/data/secure_token.dart';
import 'package:flutter_test/flutter_test.dart';

class _TokenStore implements GitHubTokenStore {
  _TokenStore([this.token = 'test-token']);

  String? token;

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> saveToken(String token) async {
    this.token = token;
  }

  @override
  Future<void> deleteToken() async {
    token = null;
  }
}

class _RecordedRequest {
  _RecordedRequest(this.uri, this.headers);

  final Uri uri;
  final Map<String, String> headers;
}

/// Answers with the prepared responses and remembers what was asked.
class _FakeArtifactHttp implements ArtifactHttpClient {
  _FakeArtifactHttp(this.responses);

  final List<ArtifactHttpResponse> responses;
  final List<_RecordedRequest> requests = <_RecordedRequest>[];
  bool closed = false;

  @override
  Future<ArtifactHttpResponse> get(
    Uri uri, {
    Map<String, String> headers = const <String, String>{},
  }) async {
    requests.add(_RecordedRequest(uri, Map<String, String>.from(headers)));
    if (responses.isEmpty) throw StateError('no fake response left');
    return responses.removeAt(0);
  }

  @override
  void close() => closed = true;
}

class _FakeFileStore implements LocalFileStore {
  _FakeFileStore({this.failOnSave = false, this.wrongSize = false});

  final bool failOnSave;
  final bool wrongSize;
  final List<String> savedNames = <String>[];

  @override
  Future<String> save(String fileName, List<int> bytes) async {
    if (failOnSave) throw StateError('disk is full');
    savedNames.add(fileName);
    return '/tmp/$fileName';
  }

  @override
  Future<bool> share(String path) async => false;

  @override
  Future<int?> lengthOf(String path) async {
    if (wrongSize) return 3;
    return 4;
  }
}

RunArtifact _artifact({
  bool expired = false,
  String archive = 'https://api.github.com/repos/example/control-room/actions/artifacts/99/zip',
}) {
  return RunArtifact(
    id: 99,
    name: 'app-release.apk',
    sizeInBytes: 4,
    expired: expired,
    workflowRunId: 4242,
    archiveDownloadUrl: Uri.parse(archive),
  );
}

ArtifactHttpResponse _redirect(String location) => ArtifactHttpResponse(
      statusCode: 302,
      headers: <String, String>{'location': location},
      bodyBytes: const <int>[],
      location: Uri.parse(location),
    );

ArtifactHttpResponse _bytes(List<int> bytes) => ArtifactHttpResponse(
      statusCode: 200,
      headers: <String, String>{'content-type': 'application/zip'},
      bodyBytes: bytes,
    );

void main() {
  group('ArtifactDownloader', () {
    test('follows the redirect, saves the zip and verifies the file', () async {
      final http = _FakeArtifactHttp(<ArtifactHttpResponse>[
        _redirect(
          'https://objects.githubusercontent.com/github-production-release-asset/abc?token=xyz',
        ),
        _bytes(<int>[0x50, 0x4b, 0x03, 0x04]),
      ]);
      final files = _FakeFileStore();
      final downloader = ArtifactDownloader(
        tokenStore: _TokenStore(),
        http: http,
        files: files,
      );

      final outcome = await downloader.download(
        _artifact(),
        repository: 'example/control-room',
        runId: 4242,
      );

      expect(outcome.success, isTrue);
      expect(outcome.localPath, '/tmp/app-release.apk-99.zip');
      expect(outcome.byteCount, 4);
      expect(outcome.failure, isNull);
      expect(files.savedNames, <String>['app-release.apk-99.zip']);
      expect(outcome.manualUrl.toString(),
          'https://github.com/example/control-room/actions/runs/4242');
    });

    test('never sends the Authorization header to the storage host', () async {
      final http = _FakeArtifactHttp(<ArtifactHttpResponse>[
        _redirect('https://objects.githubusercontent.com/github-production-release-asset/abc'),
        _bytes(<int>[0x50, 0x4b, 0x03, 0x04]),
      ]);
      final downloader = ArtifactDownloader(
        tokenStore: _TokenStore(),
        http: http,
        files: _FakeFileStore(),
      );

      await downloader.download(
        _artifact(),
        repository: 'example/control-room',
        runId: 4242,
      );

      expect(http.requests, hasLength(2));
      expect(http.requests.first.headers['Authorization'], 'Bearer test-token');
      expect(http.requests.first.uri.host, 'api.github.com');
      expect(http.requests.last.uri.host, 'objects.githubusercontent.com');
      expect(http.requests.last.headers.containsKey('Authorization'), isFalse);
    });

    test('accepts the Azure storage host GitHub uses for artifacts', () async {
      final http = _FakeArtifactHttp(<ArtifactHttpResponse>[
        _redirect('https://pipelines.actions.githubusercontent.com/abc'),
        _bytes(<int>[0x50, 0x4b, 0x03, 0x04]),
      ]);
      final downloader = ArtifactDownloader(
        tokenStore: _TokenStore(),
        http: http,
        files: _FakeFileStore(),
      );

      final outcome = await downloader.download(
        _artifact(),
        repository: 'example/control-room',
        runId: 4242,
      );

      expect(outcome.success, isTrue);
    });

    test('refuses a redirect to a host that is not GitHub storage', () async {
      final http = _FakeArtifactHttp(<ArtifactHttpResponse>[
        _redirect('https://evil.example.com/steal.zip'),
      ]);
      final files = _FakeFileStore();
      final downloader = ArtifactDownloader(
        tokenStore: _TokenStore(),
        http: http,
        files: files,
      );

      final outcome = await downloader.download(
        _artifact(),
        repository: 'example/control-room',
        runId: 4242,
      );

      expect(outcome.success, isFalse);
      expect(outcome.failure, 'unsafe_redirect');
      expect(http.requests, hasLength(1));
      expect(files.savedNames, isEmpty);
      expect(outcome.manualUrl, isNotNull);
    });

    test('refuses a redirect that is not https', () async {
      final http = _FakeArtifactHttp(<ArtifactHttpResponse>[
        _redirect('http://objects.githubusercontent.com/abc'),
      ]);
      final downloader = ArtifactDownloader(
        tokenStore: _TokenStore(),
        http: http,
        files: _FakeFileStore(),
      );

      final outcome = await downloader.download(
        _artifact(),
        repository: 'example/control-room',
        runId: 4242,
      );

      expect(outcome.success, isFalse);
      expect(outcome.failure, 'unsafe_redirect');
    });

    test('refuses a redirect that carries user information', () async {
      final http = _FakeArtifactHttp(<ArtifactHttpResponse>[
        _redirect('https://user:pass@objects.githubusercontent.com/abc'),
      ]);
      final downloader = ArtifactDownloader(
        tokenStore: _TokenStore(),
        http: http,
        files: _FakeFileStore(),
      );

      final outcome = await downloader.download(
        _artifact(),
        repository: 'example/control-room',
        runId: 4242,
      );

      expect(outcome.success, isFalse);
      expect(outcome.failure, 'unsafe_redirect');
    });

    test('an expired artifact is not downloaded at all', () async {
      final http = _FakeArtifactHttp(<ArtifactHttpResponse>[]);
      final files = _FakeFileStore();
      final downloader = ArtifactDownloader(
        tokenStore: _TokenStore(),
        http: http,
        files: files,
      );

      final outcome = await downloader.download(
        _artifact(expired: true),
        repository: 'example/control-room',
        runId: 4242,
      );

      expect(outcome.success, isFalse);
      expect(outcome.failure, 'expired');
      expect(outcome.expired, isTrue);
      expect(http.requests, isEmpty);
      expect(files.savedNames, isEmpty);
    });

    test('an archive url outside api.github.com is refused', () async {
      final http = _FakeArtifactHttp(<ArtifactHttpResponse>[]);
      final downloader = ArtifactDownloader(
        tokenStore: _TokenStore(),
        http: http,
        files: _FakeFileStore(),
      );

      final outcome = await downloader.download(
        _artifact(archive: 'https://evil.example.com/artifacts/99/zip'),
        repository: 'example/control-room',
        runId: 4242,
      );

      expect(outcome.success, isFalse);
      expect(outcome.failure, 'invalid_url');
      expect(http.requests, isEmpty);
    });

    test('rejects an API URL that is not this artifact archive endpoint', () async {
      final http = _FakeArtifactHttp(<ArtifactHttpResponse>[]);
      final downloader = ArtifactDownloader(
        tokenStore: _TokenStore(),
        http: http,
        files: _FakeFileStore(),
      );

      final outcome = await downloader.download(
        _artifact(archive: 'https://api.github.com/repos/other/repo/actions/artifacts/99/zip'),
        repository: 'example/control-room',
        runId: 4242,
      );

      expect(outcome.success, isFalse);
      expect(outcome.failure, 'invalid_url');
      expect(http.requests, isEmpty);
    });

    test('rejects a non-ZIP body even when HTTP returned 200', () async {
      final http = _FakeArtifactHttp(<ArtifactHttpResponse>[
        _redirect('https://objects.githubusercontent.com/abc'),
        _bytes(<int>[1, 2, 3, 4]),
      ]);
      final files = _FakeFileStore();
      final downloader = ArtifactDownloader(
        tokenStore: _TokenStore(),
        http: http,
        files: files,
      );

      final outcome = await downloader.download(
        _artifact(),
        repository: 'example/control-room',
        runId: 4242,
      );

      expect(outcome.success, isFalse);
      expect(outcome.failure, 'invalid_archive');
      expect(files.savedNames, isEmpty);
    });

    test('rejects a ZIP whose size differs from the GitHub artifact metadata', () async {
      final http = _FakeArtifactHttp(<ArtifactHttpResponse>[
        _redirect('https://objects.githubusercontent.com/abc'),
        _bytes(<int>[0x50, 0x4b, 0x03, 0x04, 0x00]),
      ]);
      final files = _FakeFileStore();
      final downloader = ArtifactDownloader(
        tokenStore: _TokenStore(),
        http: http,
        files: files,
      );

      final outcome = await downloader.download(
        _artifact(),
        repository: 'example/control-room',
        runId: 4242,
      );

      expect(outcome.success, isFalse);
      expect(outcome.failure, 'size_mismatch');
      expect(files.savedNames, isEmpty);
    });

    test('without a token nothing is downloaded', () async {
      final http = _FakeArtifactHttp(<ArtifactHttpResponse>[]);
      final downloader = ArtifactDownloader(
        tokenStore: _TokenStore(null),
        http: http,
        files: _FakeFileStore(),
      );

      final outcome = await downloader.download(
        _artifact(),
        repository: 'example/control-room',
        runId: 4242,
      );

      expect(outcome.success, isFalse);
      expect(outcome.failure, 'no_token');
      expect(http.requests, isEmpty);
    });

    test('a refused request is reported as a failure, not as a success', () async {
      final http = _FakeArtifactHttp(<ArtifactHttpResponse>[
        ArtifactHttpResponse(
          statusCode: 404,
          headers: const <String, String>{},
          bodyBytes: const <int>[],
        ),
      ]);
      final downloader = ArtifactDownloader(
        tokenStore: _TokenStore(),
        http: http,
        files: _FakeFileStore(),
      );

      final outcome = await downloader.download(
        _artifact(),
        repository: 'example/control-room',
        runId: 4242,
      );

      expect(outcome.success, isFalse);
      expect(outcome.failure, 'not_found');
      expect(outcome.localPath, isNull);
      expect(outcome.manualUrl, isNotNull);
    });

    test('a network failure during the download is reported', () async {
      final http = _FakeArtifactHttp(<ArtifactHttpResponse>[]);
      final downloader = ArtifactDownloader(
        tokenStore: _TokenStore(),
        http: http,
        files: _FakeFileStore(),
      );

      final outcome = await downloader.download(
        _artifact(),
        repository: 'example/control-room',
        runId: 4242,
      );

      expect(outcome.success, isFalse);
      expect(outcome.failure, 'network');
    });

    test('an empty file is not reported as a download', () async {
      final http = _FakeArtifactHttp(<ArtifactHttpResponse>[
        _redirect('https://objects.githubusercontent.com/abc'),
        _bytes(const <int>[]),
      ]);
      final files = _FakeFileStore();
      final downloader = ArtifactDownloader(
        tokenStore: _TokenStore(),
        http: http,
        files: files,
      );

      final outcome = await downloader.download(
        _artifact(),
        repository: 'example/control-room',
        runId: 4242,
      );

      expect(outcome.success, isFalse);
      expect(outcome.failure, 'empty_file');
      expect(files.savedNames, isEmpty);
    });

    test('a file that cannot be written is not reported as a success', () async {
      final http = _FakeArtifactHttp(<ArtifactHttpResponse>[
        _redirect('https://objects.githubusercontent.com/abc'),
        _bytes(<int>[0x50, 0x4b, 0x03, 0x04]),
      ]);
      final downloader = ArtifactDownloader(
        tokenStore: _TokenStore(),
        http: http,
        files: _FakeFileStore(failOnSave: true),
      );

      final outcome = await downloader.download(
        _artifact(),
        repository: 'example/control-room',
        runId: 4242,
      );

      expect(outcome.success, isFalse);
      expect(outcome.failure, 'write_failed');
      expect(outcome.manualUrl, isNotNull);
    });

    test('a file whose size does not match is not reported as a success', () async {
      final http = _FakeArtifactHttp(<ArtifactHttpResponse>[
        _redirect('https://objects.githubusercontent.com/abc'),
        _bytes(<int>[0x50, 0x4b, 0x03, 0x04]),
      ]);
      final downloader = ArtifactDownloader(
        tokenStore: _TokenStore(),
        http: http,
        files: _FakeFileStore(wrongSize: true),
      );

      final outcome = await downloader.download(
        _artifact(),
        repository: 'example/control-room',
        runId: 4242,
      );

      expect(outcome.success, isFalse);
      expect(outcome.failure, 'write_failed');
    });
  });
}
