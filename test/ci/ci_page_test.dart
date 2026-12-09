import 'dart:convert';

import 'package:control_room/data/actions/actions_cache.dart';
import 'package:control_room/data/actions/artifact_downloader.dart';
import 'package:control_room/data/actions/artifact_http_client.dart';
import 'package:control_room/data/github/github_client.dart';
import 'package:control_room/data/github/github_transport.dart';
import 'package:control_room/data/secure_token.dart';
import 'package:control_room/data/settings.dart';
import 'package:control_room/data/storage.dart';
import 'package:control_room/domain/handoff/seat_launch.dart';
import 'package:control_room/domain/language.dart';
import 'package:control_room/features/ci/ci_page.dart';
import 'package:control_room/ui/strings.dart';
import 'package:flutter/material.dart';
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
  final List<Uri> requests = <Uri>[];

  @override
  Future<ArtifactHttpResponse> get(
    Uri uri, {
    Map<String, String> headers = const <String, String>{},
  }) async {
    requests.add(uri);
    throw StateError('no network');
  }

  @override
  void close() {}
}

class _FakeFileStore implements LocalFileStore {
  @override
  Future<String> save(String fileName, List<int> bytes) async => '/tmp/$fileName';

  @override
  Future<bool> share(String path) async => false;

  @override
  Future<int?> lengthOf(String path) async => 0;
}

class _RecordingLauncher implements ExternalLinkLauncher {
  final List<Uri> launched = <Uri>[];

  @override
  Future<bool> launch(Uri uri) async {
    launched.add(uri);
    return true;
  }
}

http.Response _json(Object value) => http.Response(jsonEncode(value), 200);

Map<String, dynamic> _runJson() => <String, dynamic>{
      'id': 4242,
      'name': 'Build APK',
      'status': 'completed',
      'conclusion': 'success',
      'event': 'push',
      'head_branch': 'main',
      'head_sha': 'fc851ac8cd99df57237b17263cb63b20e38545dd',
      'run_number': 17,
      'html_url': 'https://github.com/moamenessamseja-web/control-room/actions/runs/4242',
    };

class _Harness {
  _Harness(this.transport, this.launcher, this.artifactHttp);

  final _PathTransport transport;
  final _RecordingLauncher launcher;
  final _FakeArtifactHttp artifactHttp;
}

Future<AppSettings> _settings(String? repository) async {
  final settings = AppSettings(MemoryStorage());
  await settings.setRepository(repository);
  return settings;
}

Future<void> _pump(
  WidgetTester tester, {
  required _Harness harness,
  required AppSettings settings,
  required String language,
}) async {
  // A tall surface keeps every card of the screen reachable without scrolling in the test.
  tester.view.physicalSize = const Size(1400, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  AppLanguage.code = language;
  final downloader = ArtifactDownloader(
    tokenStore: _TokenStore(),
    http: harness.artifactHttp,
    files: _FakeFileStore(),
  );
  await tester.pumpWidget(
    MaterialApp(
      home: Directionality(
        textDirection:
            language == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          body: CiPage(
            settings: settings,
            client: GitHubClient(
              tokenStore: _TokenStore(),
              transport: harness.transport,
            ),
            cache: _MemoryCache(),
            downloader: downloader,
            links: harness.launcher,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  tearDown(() => AppLanguage.code = 'ar');

  testWidgets('shows the real runs in Arabic', (tester) async {
    final harness = _Harness(
      _PathTransport(<String, http.Response>{
        '/actions/runs': _json(<String, dynamic>{
          'workflow_runs': <dynamic>[_runJson()],
        }),
      }),
      _RecordingLauncher(),
      _FakeArtifactHttp(),
    );

    await _pump(
      tester,
      harness: harness,
      settings: await _settings('example/control-room'),
      language: 'ar',
    );

    expect(find.text('Build APK'), findsOneWidget);
    expect(find.text('main · fc851ac'), findsOneWidget);
    expect(find.text('نجح'), findsOneWidget);
    expect(find.text(S.ciIntro), findsOneWidget);
    expect(find.text('الحدث: push'), findsOneWidget);
  });

  testWidgets('shows the same screen in English', (tester) async {
    final harness = _Harness(
      _PathTransport(<String, http.Response>{
        '/actions/runs': _json(<String, dynamic>{
          'workflow_runs': <dynamic>[_runJson()],
        }),
      }),
      _RecordingLauncher(),
      _FakeArtifactHttp(),
    );

    await _pump(
      tester,
      harness: harness,
      settings: await _settings('example/control-room'),
      language: 'en',
    );

    expect(find.text('Build APK'), findsOneWidget);
    expect(find.text('Success'), findsOneWidget);
    expect(find.text(S.ciIntro), findsOneWidget);
  });

  testWidgets('shows an empty state when the repository has no runs',
      (tester) async {
    final harness = _Harness(
      _PathTransport(<String, http.Response>{
        '/actions/runs': _json(<String, dynamic>{'workflow_runs': <dynamic>[]}),
      }),
      _RecordingLauncher(),
      _FakeArtifactHttp(),
    );

    await _pump(
      tester,
      harness: harness,
      settings: await _settings('example/control-room'),
      language: 'ar',
    );

    expect(find.text(S.ciRunsEmpty), findsOneWidget);
    expect(find.text('Build APK'), findsNothing);
  });

  testWidgets('asks for a repository instead of guessing one', (tester) async {
    final harness = _Harness(
      _PathTransport(<String, http.Response>{}),
      _RecordingLauncher(),
      _FakeArtifactHttp(),
    );

    await _pump(
      tester,
      harness: harness,
      settings: await _settings(null),
      language: 'ar',
    );

    expect(find.text(S.ciNoRepository), findsOneWidget);
    expect(harness.transport.paths, isEmpty);
  });

  testWidgets('shows an unauthorized answer without inventing runs',
      (tester) async {
    final harness = _Harness(
      _PathTransport(<String, http.Response>{
        '/actions/runs': http.Response('{"message":"Bad credentials"}', 401),
      }),
      _RecordingLauncher(),
      _FakeArtifactHttp(),
    );

    await _pump(
      tester,
      harness: harness,
      settings: await _settings('example/control-room'),
      language: 'ar',
    );

    expect(find.text(S.githubUnauthorized), findsOneWidget);
    expect(find.text('Build APK'), findsNothing);
  });

  testWidgets('reads the jobs and the artifacts only when a run is opened',
      (tester) async {
    final harness = _Harness(
      _PathTransport(<String, http.Response>{
        '/actions/runs': _json(<String, dynamic>{
          'workflow_runs': <dynamic>[_runJson()],
        }),
        '/jobs': _json(<String, dynamic>{
          'jobs': <dynamic>[
            <String, dynamic>{
              'id': 7,
              'name': 'build',
              'status': 'completed',
              'conclusion': 'success',
              'html_url':
                  'https://github.com/moamenessamseja-web/control-room/actions/runs/4242/job/7',
            },
          ],
        }),
        '/artifacts': _json(<String, dynamic>{
          'artifacts': <dynamic>[
            <String, dynamic>{
              'id': 99,
              'name': 'app-release.apk',
              'size_in_bytes': 2048,
              'expired': false,
              'workflow_run': <String, dynamic>{'id': 4242},
              'archive_download_url':
                  'https://api.github.com/repos/example/control-room/actions/artifacts/99/zip',
            },
          ],
        }),
      }),
      _RecordingLauncher(),
      _FakeArtifactHttp(),
    );

    await _pump(
      tester,
      harness: harness,
      settings: await _settings('example/control-room'),
      language: 'ar',
    );

    expect(harness.transport.paths, hasLength(1));
    expect(find.text('app-release.apk'), findsNothing);

    await tester.tap(find.text('Build APK'));
    await tester.pumpAndSettle();

    expect(harness.transport.paths, hasLength(3));
    expect(find.text('build'), findsOneWidget);
    expect(find.text('app-release.apk'), findsOneWidget);
    expect(find.text(S.ciSize + ': 2.0 KB'), findsOneWidget);
    expect(find.text(S.ciDownload), findsOneWidget);
  });

  testWidgets('a failed download shows the reason and the manual GitHub link',
      (tester) async {
    final harness = _Harness(
      _PathTransport(<String, http.Response>{
        '/actions/runs': _json(<String, dynamic>{
          'workflow_runs': <dynamic>[_runJson()],
        }),
        '/jobs': _json(<String, dynamic>{'jobs': <dynamic>[]}),
        '/artifacts': _json(<String, dynamic>{
          'artifacts': <dynamic>[
            <String, dynamic>{
              'id': 99,
              'name': 'app-release.apk',
              'size_in_bytes': 2048,
              'expired': false,
              'workflow_run': <String, dynamic>{'id': 4242},
              'archive_download_url':
                  'https://api.github.com/repos/example/control-room/actions/artifacts/99/zip',
            },
          ],
        }),
      }),
      _RecordingLauncher(),
      _FakeArtifactHttp(),
    );

    await _pump(
      tester,
      harness: harness,
      settings: await _settings('example/control-room'),
      language: 'ar',
    );

    await tester.tap(find.text('Build APK'));
    await tester.pumpAndSettle();

    await tester.tap(find.text(S.ciDownload));
    await tester.pumpAndSettle();

    expect(find.textContaining(S.ciDownloadFailed), findsOneWidget);
    expect(find.textContaining(S.ciDownloadNetwork), findsOneWidget);
    expect(find.text(S.ciDownloadManualHint), findsOneWidget);

    await tester.tap(find.text(S.ciOpenOnGithub).last);
    await tester.pumpAndSettle();

    expect(
      harness.launcher.launched.last.toString(),
      'https://github.com/example/control-room/actions/runs/4242',
    );
  });

  testWidgets('an expired artifact cannot be downloaded', (tester) async {
    final harness = _Harness(
      _PathTransport(<String, http.Response>{
        '/actions/runs': _json(<String, dynamic>{
          'workflow_runs': <dynamic>[_runJson()],
        }),
        '/jobs': _json(<String, dynamic>{'jobs': <dynamic>[]}),
        '/artifacts': _json(<String, dynamic>{
          'artifacts': <dynamic>[
            <String, dynamic>{
              'id': 99,
              'name': 'old-build.apk',
              'size_in_bytes': 2048,
              'expired': true,
              'workflow_run': <String, dynamic>{'id': 4242},
            },
          ],
        }),
      }),
      _RecordingLauncher(),
      _FakeArtifactHttp(),
    );

    await _pump(
      tester,
      harness: harness,
      settings: await _settings('example/control-room'),
      language: 'ar',
    );

    await tester.tap(find.text('Build APK'));
    await tester.pumpAndSettle();

    expect(find.text(S.ciArtifactExpired), findsOneWidget);
    expect(harness.artifactHttp.requests, isEmpty);

    final button = tester.widget<FilledButton>(
      find.ancestor(
        of: find.text(S.ciDownload),
        matching: find.byType(FilledButton),
      ),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('the log button opens the job page on GitHub', (tester) async {
    final harness = _Harness(
      _PathTransport(<String, http.Response>{
        '/actions/runs': _json(<String, dynamic>{
          'workflow_runs': <dynamic>[_runJson()],
        }),
        '/jobs': _json(<String, dynamic>{
          'jobs': <dynamic>[
            <String, dynamic>{
              'id': 7,
              'name': 'build',
              'status': 'completed',
              'conclusion': 'success',
              'html_url':
                  'https://github.com/moamenessamseja-web/control-room/actions/runs/4242/job/7',
            },
          ],
        }),
        '/artifacts': _json(<String, dynamic>{'artifacts': <dynamic>[]}),
      }),
      _RecordingLauncher(),
      _FakeArtifactHttp(),
    );

    await _pump(
      tester,
      harness: harness,
      settings: await _settings('example/control-room'),
      language: 'ar',
    );

    await tester.tap(find.text('Build APK'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(S.ciLogs));
    await tester.pumpAndSettle();

    expect(
      harness.launcher.launched.last.toString(),
      'https://github.com/moamenessamseja-web/control-room/actions/runs/4242/job/7',
    );
  });
}
