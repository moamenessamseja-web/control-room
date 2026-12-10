/// Reads a repository, a bounded page of branches/commits and open pull requests.
/// The initial screen is one GraphQL request; additional pages are fetched only on demand.
library;

import '../../data/github/github_client.dart';
import 'repository_models.dart';

class RepositoryOverviewRepository {
  RepositoryOverviewRepository({required GitHubClient client})
      : _client = client;

  static const int branchPageSize = 10;
  static const int pullRequestPageSize = 20;

  final GitHubClient _client;

  static const String overviewQuery = r'''
    query ControlRoomRepositoryOverview(
      $owner: String!,
      $name: String!,
      $branchPageSize: Int!,
      $pullRequestPageSize: Int!
    ) {
      repository(owner: $owner, name: $name) {
        nameWithOwner
        description
        url
        defaultBranchRef { name }
        refs(refPrefix: "refs/heads/", first: $branchPageSize) {
          nodes {
            name
            target {
              ... on Commit {
                oid
                messageHeadline
                committedDate
                url
                author { user { login } }
              }
            }
          }
          pageInfo { hasNextPage endCursor }
        }
        pullRequests(
          first: $pullRequestPageSize
          states: [OPEN]
          orderBy: { field: UPDATED_AT, direction: DESC }
        ) {
          nodes {
            number
            title
            state
            mergedAt
            isDraft
            author { login }
            baseRefName
            headRefName
            updatedAt
            url
          }
          pageInfo { hasNextPage endCursor }
        }
      }
    }
  ''';

  static const String branchesQuery = r'''
    query ControlRoomRepositoryBranches(
      $owner: String!,
      $name: String!,
      $pageSize: Int!,
      $after: String!
    ) {
      repository(owner: $owner, name: $name) {
        refs(refPrefix: "refs/heads/", first: $pageSize, after: $after) {
          nodes {
            name
            target {
              ... on Commit {
                oid
                messageHeadline
                committedDate
                url
                author { user { login } }
              }
            }
          }
          pageInfo { hasNextPage endCursor }
        }
      }
    }
  ''';

  static const String pullRequestsQuery = r'''
    query ControlRoomRepositoryPullRequests(
      $owner: String!,
      $name: String!,
      $pageSize: Int!,
      $after: String!
    ) {
      repository(owner: $owner, name: $name) {
        pullRequests(
          first: $pageSize
          after: $after
          states: [OPEN]
          orderBy: { field: UPDATED_AT, direction: DESC }
        ) {
          nodes {
            number
            title
            state
            mergedAt
            isDraft
            author { login }
            baseRefName
            headRefName
            updatedAt
            url
          }
          pageInfo { hasNextPage endCursor }
        }
      }
    }
  ''';

  static const String pullRequestDetailsQuery = r'''
    query ControlRoomPullRequestDetails(
      $owner: String!,
      $name: String!,
      $number: Int!
    ) {
      repository(owner: $owner, name: $name) {
        pullRequest(number: $number) {
          number
          title
          state
          mergedAt
          isDraft
          author { login }
          baseRefName
          headRefName
          updatedAt
          url
        }
      }
    }
  ''';

  Future<RepositoryOverview> load(String repository) async {
    final parts = _repositoryParts(repository);
    final response = await _client.queryGraphQL(
      overviewQuery,
      variables: <String, dynamic>{
        'owner': parts[0],
        'name': parts[1],
        'branchPageSize': branchPageSize,
        'pullRequestPageSize': pullRequestPageSize,
      },
    );
    final data = response.data['repository'];
    if (data is! Map<String, dynamic>) {
      throw const FormatException('GitHub did not return the repository.');
    }
    final defaultBranchRef = data['defaultBranchRef'];
    final refs = data['refs'];
    final pullRequests = data['pullRequests'];
    return RepositoryOverview(
      repository: _text(data['nameWithOwner']).isEmpty
          ? repository.trim()
          : _text(data['nameWithOwner']),
      description: _text(data['description']),
      url: _uri(data['url']),
      defaultBranch: defaultBranchRef is Map<String, dynamic>
          ? _text(defaultBranchRef['name'])
          : '',
      branches: _branches(refs),
      pullRequests: _pullRequests(pullRequests),
      branchPageInfo: _pageInfo(refs),
      pullRequestPageInfo: _pageInfo(pullRequests),
    );
  }

  Future<RepositoryBranchPage> loadMoreBranches(
    String repository, {
    required String cursor,
  }) async {
    final parts = _repositoryParts(repository);
    final response = await _client.queryGraphQL(
      branchesQuery,
      variables: <String, dynamic>{
        'owner': parts[0],
        'name': parts[1],
        'pageSize': branchPageSize,
        'after': cursor,
      },
    );
    final data = response.data['repository'];
    if (data is! Map<String, dynamic>) {
      throw const FormatException('GitHub did not return the repository branches.');
    }
    final connection = data['refs'];
    return RepositoryBranchPage(
      branches: _branches(connection),
      pageInfo: _pageInfo(connection),
    );
  }

  Future<RepositoryPullRequestPage> loadMorePullRequests(
    String repository, {
    required String cursor,
  }) async {
    final parts = _repositoryParts(repository);
    final response = await _client.queryGraphQL(
      pullRequestsQuery,
      variables: <String, dynamic>{
        'owner': parts[0],
        'name': parts[1],
        'pageSize': pullRequestPageSize,
        'after': cursor,
      },
    );
    final data = response.data['repository'];
    if (data is! Map<String, dynamic>) {
      throw const FormatException('GitHub did not return the pull requests.');
    }
    final connection = data['pullRequests'];
    return RepositoryPullRequestPage(
      pullRequests: _pullRequests(connection),
      pageInfo: _pageInfo(connection),
    );
  }

  Future<RepositoryPullRequest> readPullRequest(
    String repository, {
    required int number,
  }) async {
    final parts = _repositoryParts(repository);
    final response = await _client.queryGraphQL(
      pullRequestDetailsQuery,
      variables: <String, dynamic>{
        'owner': parts[0],
        'name': parts[1],
        'number': number,
      },
    );
    final data = response.data['repository'];
    if (data is! Map<String, dynamic> || data['pullRequest'] is! Map<String, dynamic>) {
      throw const FormatException('GitHub did not return this pull request.');
    }
    return _parsePullRequest(data['pullRequest'] as Map<String, dynamic>);
  }

  List<String> _repositoryParts(String repository) {
    final parts = repository.trim().split('/');
    if (parts.length != 2 ||
        parts.any((part) => part.isEmpty) ||
        !RegExp(r'^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$').hasMatch(repository.trim())) {
      throw const FormatException('Repository must use owner/name format.');
    }
    return parts;
  }

  List<RepositoryBranch> _branches(Object? connection) {
    if (connection is! Map<String, dynamic> || connection['nodes'] is! List) {
      return const <RepositoryBranch>[];
    }
    final result = <RepositoryBranch>[];
    for (final raw in connection['nodes'] as List) {
      if (raw is! Map<String, dynamic> || raw['name'] is! String) continue;
      final target = raw['target'];
      result.add(RepositoryBranch(
        name: raw['name'] as String,
        commit: target is Map<String, dynamic> ? _parseCommit(target) : null,
      ));
    }
    return List<RepositoryBranch>.unmodifiable(result);
  }

  RepositoryCommit? _parseCommit(Map<String, dynamic> raw) {
    final sha = raw['oid'];
    if (sha is! String || sha.isEmpty) return null;
    final author = raw['author'];
    final user = author is Map<String, dynamic> ? author['user'] : null;
    return RepositoryCommit(
      sha: sha,
      message: _text(raw['messageHeadline']),
      author: user is Map<String, dynamic> ? _text(user['login']) : '',
      committedAt: DateTime.tryParse(_text(raw['committedDate'])),
      url: _uri(raw['url']),
    );
  }

  List<RepositoryPullRequest> _pullRequests(Object? connection) {
    if (connection is! Map<String, dynamic> || connection['nodes'] is! List) {
      return const <RepositoryPullRequest>[];
    }
    final result = <RepositoryPullRequest>[];
    for (final raw in connection['nodes'] as List) {
      if (raw is! Map<String, dynamic>) continue;
      if (raw['number'] is! int) continue;
      result.add(_parsePullRequest(raw));
    }
    return List<RepositoryPullRequest>.unmodifiable(result);
  }

  RepositoryPullRequest _parsePullRequest(Map<String, dynamic> raw) {
    final author = raw['author'];
    final stateText = _text(raw['state']).toUpperCase();
    final merged = raw['mergedAt'] != null || stateText == 'MERGED';
    final state = merged
        ? PullRequestState.merged
        : stateText == 'OPEN'
            ? PullRequestState.open
            : stateText == 'CLOSED'
                ? PullRequestState.closed
                : PullRequestState.unknown;
    return RepositoryPullRequest(
      number: raw['number'] is int ? raw['number'] as int : 0,
      title: _text(raw['title']),
      state: state,
      isDraft: raw['isDraft'] == true,
      author: author is Map<String, dynamic> ? _text(author['login']) : '',
      baseBranch: _text(raw['baseRefName']),
      headBranch: _text(raw['headRefName']),
      updatedAt: DateTime.tryParse(_text(raw['updatedAt'])),
      url: _uri(raw['url']),
    );
  }

  RepositoryPageInfo _pageInfo(Object? connection) {
    if (connection is! Map<String, dynamic>) return const RepositoryPageInfo();
    final raw = connection['pageInfo'];
    if (raw is! Map<String, dynamic>) return const RepositoryPageInfo();
    final cursor = raw['endCursor'];
    return RepositoryPageInfo(
      hasNextPage: raw['hasNextPage'] == true,
      endCursor: cursor is String && cursor.isNotEmpty ? cursor : null,
    );
  }

  String _text(Object? value) => value is String ? value : '';

  Uri? _uri(Object? value) {
    if (value is! String || value.isEmpty) return null;
    final uri = Uri.tryParse(value);
    return uri != null && uri.hasScheme ? uri : null;
  }
}
