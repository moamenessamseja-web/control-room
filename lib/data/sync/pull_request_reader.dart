/// Reads the real state of the pull requests of a repository in ONE GraphQL query.
///
/// The query returns the default branch and the recent pull requests with their actual state
/// (open, closed, merged), so the inbox can tell a pull request that waits for the owner from
/// one that was already merged. Nothing is written to GitHub.
library;

import '../../domain/inbox/inbox_source.dart';
import '../github/github_client.dart';

class PullRequestReader {
  PullRequestReader({required GitHubClient client, int pageSize = 50})
      : _client = client,
        _pageSize = pageSize;

  final GitHubClient _client;
  final int _pageSize;

  /// One query for the whole screen: the branch the repository reads from and the state of its
  /// pull requests. The states are asked for explicitly, so a merged pull request is seen as
  /// merged and not as an open one.
  static const String query = r'''
    query ControlRoomInboxPullRequests($owner: String!, $name: String!, $pageSize: Int!) {
      repository(owner: $owner, name: $name) {
        defaultBranchRef { name }
        pullRequests(
          first: $pageSize
          orderBy: {field: UPDATED_AT, direction: DESC}
          states: [OPEN, CLOSED, MERGED]
        ) {
          nodes {
            number
            state
            mergedAt
            isDraft
            title
            url
            updatedAt
            author { login }
            baseRefName
            headRefName
          }
        }
      }
    }
  ''';

  Future<RepositoryPullRequests> read(String repository) async {
    final parts = repository.trim().split('/');
    if (parts.length != 2 || parts.any((part) => part.isEmpty)) {
      throw const FormatException('Repository must use owner/name format.');
    }
    final response = await _client.queryGraphQL(query, variables: <String, dynamic>{
      'owner': parts[0],
      'name': parts[1],
      'pageSize': _pageSize,
    });
    final data = response.data['repository'];
    if (data is! Map<String, dynamic>) {
      throw const FormatException('GitHub did not return the repository.');
    }
    final branchRef = data['defaultBranchRef'];
    final defaultBranch = branchRef is Map<String, dynamic> && branchRef['name'] is String
        ? branchRef['name'] as String
        : 'main';

    final byNumber = <int, InboxPullRequest>{};
    final connection = data['pullRequests'];
    final nodes = connection is Map<String, dynamic> ? connection['nodes'] : null;
    if (nodes is List) {
      for (final node in nodes) {
        if (node is! Map<String, dynamic>) continue;
        final number = node['number'];
        if (number is! int) continue;
        final author = node['author'];
        final url = node['url'];
        byNumber[number] = InboxPullRequest(
          number: number,
          state: (node['state'] ?? '').toString(),
          merged: node['mergedAt'] != null,
          isDraft: node['isDraft'] == true,
          title: (node['title'] ?? '').toString(),
          author: author is Map<String, dynamic> ? (author['login'] ?? '').toString() : '',
          baseBranch: (node['baseRefName'] ?? '').toString(),
          headBranch: (node['headRefName'] ?? '').toString(),
          url: url is String ? Uri.tryParse(url) : null,
          updatedAt: DateTime.tryParse((node['updatedAt'] ?? '').toString()),
        );
      }
    }
    return RepositoryPullRequests(
      defaultBranch: defaultBranch,
      byNumber: Map<int, InboxPullRequest>.unmodifiable(byNumber),
    );
  }
}
