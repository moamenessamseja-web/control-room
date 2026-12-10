import 'dart:convert';

import 'package:control_room/data/github/github_client.dart';
import 'package:control_room/data/github/github_transport.dart';
import 'package:control_room/data/secure_token.dart';
import 'package:control_room/domain/github/github_errors.dart';
import 'package:control_room/features/repos/repository_models.dart';
import 'package:control_room/features/repos/repository_repository.dart';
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

class _QueueTransport implements GitHubTransport {
  _QueueTransport(this.responses);

  final List<http.Response> responses;
  final List<Uri> uris = <Uri>[];
  final List<Object?> bodies = <Object?>[];

  @override
  Future<http.Response> send({
    required String method,
    required Uri uri,
    required Map<String, String> headers,
    Object? body,
  }) async {
    uris.add(uri);
    bodies.add(body);
    return responses.removeAt(0);
  }

  @override
  void close() {}
}

http.Response _json(Map<String, dynamic> value, {int status = 200}) =>
    http.Response(jsonEncode(value), status);

void main() {
  test('one initial GraphQL query returns repository, branches, commits and open PRs', () async {
    final transport = _QueueTransport([
      _json({
        'data': {
          'repository': {
            'nameWithOwner': 'owner/repo',
            'description': 'A real repository',
            'url': 'https://github.com/owner/repo',
            'defaultBranchRef': {'name': 'main'},
            'refs': {
              'nodes': [
                {
                  'name': 'main',
                  'target': {
                    'oid': 'abc123',
                    'messageHeadline': 'Latest commit',
                    'committedDate': '2026-12-10T10:00:00Z',
                    'url': 'https://github.com/owner/repo/commit/abc123',
                    'author': {'user': {'login': 'moamen'}},
                  },
                },
              ],
              'pageInfo': {'hasNextPage': true, 'endCursor': 'branch-cursor'},
            },
            'pullRequests': {
              'nodes': [
                {
                  'number': 14,
                  'title': 'T-06 reconciliation',
                  'state': 'OPEN',
                  'mergedAt': null,
                  'isDraft': false,
                  'author': {'login': 'moamen'},
                  'baseRefName': 'main',
                  'headRefName': 'agent/T-06',
                  'updatedAt': '2026-12-10T11:00:00Z',
                  'url': 'https://github.com/owner/repo/pull/14',
                },
              ],
              'pageInfo': {'hasNextPage': true, 'endCursor': 'pr-cursor'},
            },
          },
        },
      }),
    ]);
    final client = GitHubClient(tokenStore: _TokenStore(), transport: transport);
    final repository = RepositoryOverviewRepository(client: client);

    final result = await repository.load('owner/repo');

    expect(transport.uris, hasLength(1));
    expect(transport.uris.single.path, '/graphql');
    final query = (transport.bodies.single as Map<String, dynamic>)['query'] as String;
    expect(query, contains('refs(refPrefix: "refs/heads/"'));
    expect(query, contains('pullRequests('));
    expect(query, contains('messageHeadline'));
    expect(query, contains('mergedAt'));
    expect(result.repository, 'owner/repo');
    expect(result.defaultBranch, 'main');
    expect(result.branches.single.commit?.sha, 'abc123');
    expect(result.branches.single.commit?.author, 'moamen');
    expect(result.pullRequests.single.number, 14);
    expect(result.pullRequests.single.state, PullRequestState.open);
    expect(result.branchPageInfo.endCursor, 'branch-cursor');
    expect(result.pullRequestPageInfo.hasNextPage, isTrue);
    client.close();
  });

  test('pagination is requested only when explicitly asked', () async {
    final transport = _QueueTransport([
      _json({
        'data': {
          'repository': {
            'nameWithOwner': 'owner/repo',
            'description': '',
            'url': 'https://github.com/owner/repo',
            'defaultBranchRef': {'name': 'main'},
            'refs': {
              'nodes': [],
              'pageInfo': {'hasNextPage': true, 'endCursor': 'next-branch'},
            },
            'pullRequests': {
              'nodes': [],
              'pageInfo': {'hasNextPage': true, 'endCursor': 'next-pr'},
            },
          },
        },
      }),
      _json({
        'data': {
          'repository': {
            'refs': {
              'nodes': [{'name': 'release'}],
              'pageInfo': {'hasNextPage': false, 'endCursor': null},
            },
          },
        },
      }),
      _json({
        'data': {
          'repository': {
            'pullRequests': {
              'nodes': [],
              'pageInfo': {'hasNextPage': false, 'endCursor': null},
            },
          },
        },
      }),
    ]);
    final client = GitHubClient(tokenStore: _TokenStore(), transport: transport);
    final repository = RepositoryOverviewRepository(client: client);

    final first = await repository.load('owner/repo');
    expect(transport.uris, hasLength(1));
    final nextBranches = await repository.loadMoreBranches(
      first.repository,
      cursor: first.branchPageInfo.endCursor!,
    );
    final nextPullRequests = await repository.loadMorePullRequests(
      first.repository,
      cursor: first.pullRequestPageInfo.endCursor!,
    );

    expect(transport.uris, hasLength(3));
    final branchVariables =
        (transport.bodies[1] as Map<String, dynamic>)['variables'] as Map<String, dynamic>;
    final pullRequestVariables =
        (transport.bodies[2] as Map<String, dynamic>)['variables'] as Map<String, dynamic>;
    expect(branchVariables['after'], 'next-branch');
    expect(pullRequestVariables['after'], 'next-pr');
    expect(nextBranches.branches.single.name, 'release');
    expect(nextPullRequests.pullRequests, isEmpty);
    client.close();
  });

  test('a pull request detail refresh reports merged rather than assuming open', () async {
    final transport = _QueueTransport([
      _json({
        'data': {
          'repository': {
            'pullRequest': {
              'number': 14,
              'title': 'T-06 reconciliation',
              'state': 'CLOSED',
              'mergedAt': '2026-12-10T12:00:00Z',
              'isDraft': false,
              'author': {'login': 'moamen'},
              'baseRefName': 'main',
              'headRefName': 'agent/T-06',
              'updatedAt': '2026-12-10T12:00:00Z',
              'url': 'https://github.com/owner/repo/pull/14',
            },
          },
        },
      }),
    ]);
    final client = GitHubClient(tokenStore: _TokenStore(), transport: transport);
    final pullRequest = await RepositoryOverviewRepository(client: client)
        .readPullRequest('owner/repo', number: 14);

    expect(pullRequest.state, PullRequestState.merged);
    expect(pullRequest.author, 'moamen');
    expect(pullRequest.baseBranch, 'main');
    client.close();
  });

  test('GitHub permission errors remain explicit and are not converted into empty data', () async {
    final transport = _QueueTransport([
      http.Response('{"message":"Forbidden"}', 403),
    ]);
    final client = GitHubClient(tokenStore: _TokenStore(), transport: transport);

    await expectLater(
      RepositoryOverviewRepository(client: client).load('owner/repo'),
      throwsA(isA<GitHubApiException>()
          .having((error) => error.statusCode, 'status', 403)
          .having((error) => error.isRateLimit, 'rate limit', isFalse)),
    );
    client.close();
  });

  test('missing optional repository fields are parsed defensively', () async {
    final transport = _QueueTransport([
      _json({
        'data': {
          'repository': {
            'nameWithOwner': 'owner/repo',
            'refs': {'nodes': [{'name': 'main', 'target': null}]},
            'pullRequests': {'nodes': []},
          },
        },
      }),
    ]);
    final client = GitHubClient(tokenStore: _TokenStore(), transport: transport);
    final result = await RepositoryOverviewRepository(client: client).load('owner/repo');

    expect(result.description, isEmpty);
    expect(result.defaultBranch, isEmpty);
    expect(result.branches.single.commit, isNull);
    expect(result.pullRequests, isEmpty);
    client.close();
  });
}
