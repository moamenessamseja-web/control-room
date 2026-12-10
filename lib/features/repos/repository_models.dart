class RepositoryCommit {
  const RepositoryCommit({
    required this.sha,
    required this.message,
    required this.author,
    required this.committedAt,
    required this.url,
  });

  final String sha;
  final String message;
  final String author;
  final DateTime? committedAt;
  final Uri? url;
}

class RepositoryBranch {
  const RepositoryBranch({required this.name, required this.commit});

  final String name;
  final RepositoryCommit? commit;
}

enum PullRequestState { open, closed, merged, unknown }

class RepositoryPullRequest {
  const RepositoryPullRequest({
    required this.number,
    required this.title,
    required this.state,
    required this.isDraft,
    required this.author,
    required this.baseBranch,
    required this.headBranch,
    required this.updatedAt,
    required this.url,
  });

  final int number;
  final String title;
  final PullRequestState state;
  final bool isDraft;
  final String author;
  final String baseBranch;
  final String headBranch;
  final DateTime? updatedAt;
  final Uri? url;
}

class RepositoryPageInfo {
  const RepositoryPageInfo({this.hasNextPage = false, this.endCursor});

  final bool hasNextPage;
  final String? endCursor;
}

class RepositoryOverview {
  const RepositoryOverview({
    required this.repository,
    required this.description,
    required this.url,
    required this.defaultBranch,
    required this.branches,
    required this.pullRequests,
    required this.branchPageInfo,
    required this.pullRequestPageInfo,
  });

  final String repository;
  final String description;
  final Uri? url;
  final String defaultBranch;
  final List<RepositoryBranch> branches;
  final List<RepositoryPullRequest> pullRequests;
  final RepositoryPageInfo branchPageInfo;
  final RepositoryPageInfo pullRequestPageInfo;

  RepositoryOverview copyWith({
    List<RepositoryBranch>? branches,
    List<RepositoryPullRequest>? pullRequests,
    RepositoryPageInfo? branchPageInfo,
    RepositoryPageInfo? pullRequestPageInfo,
  }) {
    return RepositoryOverview(
      repository: repository,
      description: description,
      url: url,
      defaultBranch: defaultBranch,
      branches: branches ?? this.branches,
      pullRequests: pullRequests ?? this.pullRequests,
      branchPageInfo: branchPageInfo ?? this.branchPageInfo,
      pullRequestPageInfo: pullRequestPageInfo ?? this.pullRequestPageInfo,
    );
  }
}

class RepositoryBranchPage {
  const RepositoryBranchPage({required this.branches, required this.pageInfo});

  final List<RepositoryBranch> branches;
  final RepositoryPageInfo pageInfo;
}

class RepositoryPullRequestPage {
  const RepositoryPullRequestPage({required this.pullRequests, required this.pageInfo});

  final List<RepositoryPullRequest> pullRequests;
  final RepositoryPageInfo pageInfo;
}
