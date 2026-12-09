import 'dart:convert';

import 'package:control_room/data/github/github_client.dart';
import 'package:control_room/data/github/github_transport.dart';
import 'package:control_room/data/secure_token.dart';
import 'package:control_room/domain/github/github_errors.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

class FakeTokenStore implements GitHubTokenStore {
  FakeTokenStore([this.token = 'test-token']);

  String? token;

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> saveToken(String value) async {\n    token = value;\n  }

  @override
  Future<void> deleteToken() async {\n    token = null;\n  }
}

class FakeTransport implements GitHubTransport {
  FakeTransport(this.response);

  final http.Response response;
  String? method;
  Uri? uri;
  Map<String, String>? headers;
  Object? body;
  bool closed = false;

  @override
  Future<http.Response> send({
    required String method,
    required Uri uri,
    required Map<String, String> headers,
    Object? body,
  }) async {
    this.method = method;
    this.uri = uri;
    this.headers = headers;
    this.body = body;
    return response;
  }

  @override
  void close() => closed = true;
}

http.Response _response(
  int status,
  String body, {
  Map<String, String> headers = const {},
}) {
  return http.Response(body, status, headers: headers);
}

void main() {
  group('GitHubClient', () {
    test('tests the viewer through GraphQL and parses rate limit data', () async {
      final transport = FakeTransport(_response(
        200,
        jsonEncode({
          'data': {
            'viewer': {'login': 'moamen-test'},
            'rateLimit': {'limit': 5000, 'remaining': 4321, 'used': 679},
          },
        }),
        headers: {'x-ratelimit-limit': '5000', 'x-ratelimit-remaining': '4321'},
      ));
      final client = GitHubClient(tokenStore: FakeTokenStore(), transport: transport);

      final result = await client.testConnection();

      expect(result.login, 'moamen-test');
      expect(result.rateLimit.remaining, 4321);
      expect(transport.method, 'POST');
      expect(transport.uri!.host, 'api.github.com');
      expect(transport.uri!.path, '/graphql');
      expect(transport.headers!['Authorization'], 'Bearer test-token');
      expect(transport.headers!['X-GitHub-Api-Version'], '2022-11-28');
      expect((transport.body as Map<String, dynamic>)['query'], contains('ControlRoomViewer'));
      client.close();
      expect(transport.closed, isTrue);
    });

    test('rejects GraphQL mutations before transport', () async {
      final transport = FakeTransport(_response(200, '{}'));
      final client = GitHubClient(tokenStore: FakeTokenStore(), transport: transport);
      await expectLater(
        client.queryGraphQL('mutation { deleteRepository(input: {}) { clientMutationId } }'),
        throwsArgumentError,
      );
      expect(transport.uri, isNull);
    });

    test('GET REST is pinned to api.github.com and returns decoded data', () async {
      final transport = FakeTransport(_response(200, '{"login":"octocat"}'));
      final client = GitHubClient(tokenStore: FakeTokenStore(), transport: transport);

      final result = await client.getRest('/user', queryParameters: {'x': '1'});

      expect(result.data['login'], 'octocat');
      expect(transport.method, 'GET');
      expect(transport.uri!.host, 'api.github.com');
      expect(transport.uri!.path, '/user');
      expect(transport.uri!.queryParameters['x'], '1');
      expect(transport.body, isNull);
    });

    test('does not send a request when no token exists', () async {
      final transport = FakeTransport(_response(200, '{}'));
      final client = GitHubClient(tokenStore: FakeTokenStore(null), transport: transport);

      await expectLater(
        client.getRest('/user'),
        throwsA(isA<GitHubApiException>().having((e) => e.statusCode, 'status', 0)),
      );
      expect(transport.uri, isNull);
    });

    test('maps 401 to unauthorized', () async {
      final client = GitHubClient(
        tokenStore: FakeTokenStore(),
        transport: FakeTransport(_response(401, '{"message":"Bad credentials"}')),
      );
      await expectLater(
        client.getRest('/user'),
        throwsA(isA<GitHubApiException>()
            .having((e) => e.statusCode, 'status', 401)
            .having((e) => e.message, 'message', contains('invalid or expired'))),
      );
    });

    test('maps 403 permission failure separately from rate limit', () async {
      final client = GitHubClient(
        tokenStore: FakeTokenStore(),
        transport: FakeTransport(_response(403, '{"message":"Forbidden"}')),
      );
      await expectLater(
        client.getRest('/user'),
        throwsA(isA<GitHubApiException>()
            .having((e) => e.statusCode, 'status', 403)
            .having((e) => e.isRateLimit, 'rate limit', isFalse)
            .having((e) => e.message, 'message', contains('permissions'))),
      );
    });

    test('recognizes 403 rate limit from response headers', () async {
      final client = GitHubClient(
        tokenStore: FakeTokenStore(),
        transport: FakeTransport(_response(
          403,
          '{"message":"API rate limit exceeded"}',
          headers: {'x-ratelimit-remaining': '0', 'x-ratelimit-reset': '1900000000'},
        )),
      );
      await expectLater(
        client.getRest('/user'),
        throwsA(isA<GitHubApiException>()
            .having((e) => e.isRateLimit, 'rate limit', isTrue)
            .having((e) => e.rateLimitRemaining, 'remaining', 0)
            .having((e) => e.rateLimitReset, 'reset', isNotNull)),
      );
    });

    test('recognizes secondary 403 rate limits from the response message', () async {
      final client = GitHubClient(
        tokenStore: FakeTokenStore(),
        transport: FakeTransport(_response(
          403,
          '{"message":"You have exceeded a secondary rate limit."}',
        )),
      );
      await expectLater(
        client.getRest('/user'),
        throwsA(isA<GitHubApiException>()
            .having((e) => e.statusCode, 'status', 403)
            .having((e) => e.isRateLimit, 'rate limit', isTrue)
            .having((e) => e.message, 'message', contains('rate limit'))),
      );
    });

    test('maps 404 to unavailable resource', () async {
      final client = GitHubClient(
        tokenStore: FakeTokenStore(),
        transport: FakeTransport(_response(404, '{"message":"Not Found"}')),
      );
      await expectLater(
        client.getRest('/repos/example/missing'),
        throwsA(isA<GitHubApiException>()
            .having((e) => e.statusCode, 'status', 404)
            .having((e) => e.message, 'message', contains('unavailable'))),
      );
    });

    test('recognizes 429 as rate limiting', () async {
      final client = GitHubClient(
        tokenStore: FakeTokenStore(),
        transport: FakeTransport(_response(429, '{}')),
      );
      await expectLater(
        client.getRest('/user'),
        throwsA(isA<GitHubApiException>()
            .having((e) => e.statusCode, 'status', 429)
            .having((e) => e.isRateLimit, 'rate limit', isTrue)),
      );
    });

    test('rejects absolute URLs before transport', () async {
      final transport = FakeTransport(_response(200, '{}'));
      final client = GitHubClient(tokenStore: FakeTokenStore(), transport: transport);
      await expectLater(client.getRest('https://example.com/user'), throwsArgumentError);
      expect(transport.uri, isNull);
    });
  });
}
