/// The raw facts the inbox is built from.
///
/// They are read from GitHub by lib/data/sync and translated here, so the builder never has to
/// know anything about HTTP or about the shape of an API answer.
library;

/// One workflow run, reduced to what the inbox needs.
class InboxCiRun {
  const InboxCiRun({
    required this.id,
    required this.name,
    required this.status,
    required this.conclusion,
    required this.branch,
    required this.title,
    this.runNumber,
    this.url,
    this.updatedAt,
  });

  final int id;

  /// The name of the workflow.
  final String name;

  /// The status of the run while it moves: queued, in_progress, completed.
  final String status;

  /// The verdict of a finished run: success, failure, cancelled, ... Empty while it moves.
  final String conclusion;

  /// The branch the run belongs to.
  final String branch;

  /// The title GitHub shows for the run.
  final String title;

  final int? runNumber;
  final Uri? url;
  final DateTime? updatedAt;

  /// True only when GitHub says the run finished with a failure conclusion.
  bool get failed => conclusion.toLowerCase() == 'failure';
}

/// The actual state of one pull request, as GitHub reports it.
///
/// GitHub reports a merged pull request as CLOSED plus a merge date; both are kept so the
/// screen never has to guess whether a delivery happened.
class InboxPullRequest {
  const InboxPullRequest({
    required this.number,
    required this.state,
    required this.merged,
    required this.isDraft,
    required this.title,
    required this.author,
    required this.baseBranch,
    required this.headBranch,
    this.url,
    this.updatedAt,
  });

  final int number;

  /// OPEN or CLOSED, exactly as GitHub reports it.
  final String state;

  /// True when the pull request was really merged.
  final bool merged;

  final bool isDraft;
  final String title;
  final String author;
  final String baseBranch;
  final String headBranch;
  final Uri? url;
  final DateTime? updatedAt;

  /// True when the pull request is open and can still be merged.
  bool get isOpen => state.toUpperCase() == 'OPEN' && !merged;

  /// True when the pull request was closed and never merged.
  bool get isClosedWithoutMerge => !isOpen && !merged;
}

/// The pull requests of a repository, with the branch the repository reads from.
class RepositoryPullRequests {
  const RepositoryPullRequests({
    required this.defaultBranch,
    required this.byNumber,
  });

  final String defaultBranch;

  /// The pull requests that were read, by their number. A pull request that was not read is
  /// simply absent: its state stays unknown.
  final Map<int, InboxPullRequest> byNumber;
}
