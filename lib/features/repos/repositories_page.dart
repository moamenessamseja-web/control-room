import 'package:flutter/material.dart';

import '../../data/github/github_client.dart';
import '../../data/settings.dart';
import '../../domain/github/github_errors.dart';
import '../../domain/handoff/seat_launch.dart';
import '../../ui/strings.dart';
import 'repository_models.dart';
import 'repository_repository.dart';

class RepositoriesPage extends StatefulWidget {
  const RepositoriesPage({
    super.key,
    required this.settings,
    required this.client,
    required this.links,
  });

  final AppSettings settings;
  final GitHubClient client;
  final ExternalLinkLauncher links;

  @override
  State<RepositoriesPage> createState() => _RepositoriesPageState();
}

class _RepositoriesPageState extends State<RepositoriesPage> {
  late final TextEditingController _repositoryController =
      TextEditingController(text: widget.settings.repository ?? '');
  late final RepositoryOverviewRepository _repository =
      RepositoryOverviewRepository(client: widget.client);

  RepositoryOverview? _snapshot;
  bool _loading = false;
  bool _loadingBranches = false;
  bool _loadingPullRequests = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.settings.repository != null) {
      _load(widget.settings.repository!, persist: false);
    }
  }

  @override
  void dispose() {
    _repositoryController.dispose();
    super.dispose();
  }

  Future<void> _load(String repository, {bool persist = true}) async {
    final name = repository.trim();
    if (!RegExp(r'^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+
    setState(() {
      _loading = true;
      _error = null;
      _snapshot = null;
    });
    try {
      if (persist) await widget.settings.setRepository(name);
      final result = await _repository.load(name);
      if (mounted) setState(() => _snapshot = result);
    } catch (error) {
      if (mounted) setState(() => _error = _errorText(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadMoreBranches() async {
    final snapshot = _snapshot;
    final cursor = snapshot?.branchPageInfo.endCursor;
    if (snapshot == null || cursor == null || _loadingBranches) return;
    setState(() => _loadingBranches = true);
    try {
      final page = await _repository.loadMoreBranches(
        snapshot.repository,
        cursor: cursor,
      );
      if (!mounted) return;
      setState(() {
        _snapshot = snapshot.copyWith(
          branches: [...snapshot.branches, ...page.branches],
          branchPageInfo: page.pageInfo,
        );
      });
    } catch (error) {
      if (mounted) setState(() => _error = _errorText(error));
    } finally {
      if (mounted) setState(() => _loadingBranches = false);
    }
  }

  Future<void> _loadMorePullRequests() async {
    final snapshot = _snapshot;
    final cursor = snapshot?.pullRequestPageInfo.endCursor;
    if (snapshot == null || cursor == null || _loadingPullRequests) return;
    setState(() => _loadingPullRequests = true);
    try {
      final page = await _repository.loadMorePullRequests(
        snapshot.repository,
        cursor: cursor,
      );
      if (!mounted) return;
      setState(() {
        _snapshot = snapshot.copyWith(
          pullRequests: [...snapshot.pullRequests, ...page.pullRequests],
          pullRequestPageInfo: page.pageInfo,
        );
      });
    } catch (error) {
      if (mounted) setState(() => _error = _errorText(error));
    } finally {
      if (mounted) setState(() => _loadingPullRequests = false);
    }
  }

  String _errorText(Object error) {
    if (error is GitHubApiException) {
      if (error.statusCode == 0) {
        return error.message.startsWith('Add a GitHub token')
            ? S.inboxNoToken
            : S.githubNetworkError;
      }
      if (error.statusCode == 401) return S.githubUnauthorized;
      if (error.statusCode == 403) {
        return error.isRateLimit ? S.githubRateLimited : S.githubForbidden;
      }
      if (error.statusCode == 404) return S.githubNotFound;
      if (error.statusCode == 429) return S.githubRateLimited;
      if (error.statusCode == 200) return S.reposBadResponse;
    }
    if (error is FormatException) return S.reposBadResponse;
    return S.reposUnknownError;
  }

  Future<void> _open(Uri? uri) async {
    if (uri == null) return;
    try {
      final opened = await widget.links.launch(uri);
      if (!opened && mounted) _showMessage(S.githubNetworkError);
    } catch (_) {
      if (mounted) _showMessage(S.githubNetworkError);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _showPullRequest(RepositoryPullRequest summary) {
    final snapshot = _snapshot;
    if (snapshot == null) return;
    final future = _repository.readPullRequest(
      snapshot.repository,
      number: summary.number,
    );
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: FutureBuilder<RepositoryPullRequest>(
          future: future,
          builder: (context, result) {
            if (result.connectionState != ConnectionState.done) {
              return Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 12),
                    Text(S.reposDetailsLoading),
                  ],
                ),
              );
            }
            if (result.hasError || !result.hasData) {
              final message = result.error == null
                  ? S.reposDetailsFailed
                  : _errorText(result.error!);
              return Padding(
                padding: const EdgeInsets.all(24),
                child: Text(message),
              );
            }
            final pullRequest = result.data!;
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '#${pullRequest.number} · ${pullRequest.title}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      Chip(label: Text(_stateLabel(pullRequest.state))),
                      if (pullRequest.isDraft) Chip(label: Text(S.reposDraft)),
                    ],
                  ),
                  _detail(S.reposAuthor, pullRequest.author),
                  _detail(S.reposBase, pullRequest.baseBranch),
                  _detail(S.reposHead, pullRequest.headBranch),
                  _detail(
                    S.reposUpdated,
                    pullRequest.updatedAt?.toUtc().toIso8601String() ?? '',
                  ),
                  if (pullRequest.url != null)
                    OutlinedButton.icon(
                      onPressed: () => _open(pullRequest.url),
                      icon: const Icon(Icons.open_in_new),
                      label: Text(S.reposOpenOnGithub),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _detail(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 3),
            SelectableText(value.isEmpty ? S.notAvailable : value),
          ],
        ),
      );

  String _stateLabel(PullRequestState state) {
    switch (state) {
      case PullRequestState.open:
        return S.reposStateOpen;
      case PullRequestState.closed:
        return S.reposStateClosed;
      case PullRequestState.merged:
        return S.reposStateMerged;
      case PullRequestState.unknown:
        return S.reposStateUnknown;
    }
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = _snapshot;
    return RefreshIndicator(
      onRefresh: () => _load(_repositoryController.text, persist: false),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Text(S.reposIntro, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 12),
          TextField(
            controller: _repositoryController,
            textDirection: TextDirection.ltr,
            autocorrect: false,
            decoration: InputDecoration(
              labelText: S.repositoryOwnerName,
              hintText: 'owner/repository',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                tooltip: S.reposLoad,
                onPressed: _loading ? null : () => _load(_repositoryController.text),
                icon: const Icon(Icons.sync),
              ),
            ),
            onSubmitted: (value) => _load(value),
          ),
          if (_loading) const LinearProgressIndicator(),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          if (snapshot == null && !_loading && _error == null)
            Padding(
              padding: const EdgeInsets.only(top: 28),
              child: Text(S.reposNoRepository),
            ),
          if (snapshot != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      snapshot.repository,
                      textDirection: TextDirection.ltr,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    if (snapshot.description.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(snapshot.description),
                    ],
                    const SizedBox(height: 8),
                    _detail(S.reposDefaultBranch, snapshot.defaultBranch),
                    if (snapshot.url != null)
                      TextButton.icon(
                        onPressed: () => _open(snapshot.url),
                        icon: const Icon(Icons.open_in_new),
                        label: Text(S.reposOpenOnGithub),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(S.reposBranches, style: Theme.of(context).textTheme.titleLarge),
            if (snapshot.branches.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(S.reposNoBranches),
              ),
            for (final branch in snapshot.branches)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.call_split),
                  title: Text(branch.name, textDirection: TextDirection.ltr),
                  subtitle: Text(
                    branch.commit == null
                        ? S.notAvailable
                        : [
                            branch.commit!.message,
                            branch.commit!.sha,
                            branch.commit!.author,
                            branch.commit!.committedAt?.toUtc().toIso8601String() ?? '',
                          ].where((value) => value.isNotEmpty).join('\n'),
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: branch.commit?.url == null
                      ? null
                      : IconButton(
                          tooltip: S.reposBranchCommit,
                          onPressed: () => _open(branch.commit?.url),
                          icon: const Icon(Icons.open_in_new),
                        ),
                ),
              ),
            if (snapshot.branchPageInfo.hasNextPage &&
                snapshot.branchPageInfo.endCursor != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: _loadingBranches ? null : _loadMoreBranches,
                  child: Text(
                    _loadingBranches ? S.reposDetailsLoading : S.reposLoadMoreBranches,
                  ),
                ),
              ),
            const Divider(height: 32),
            Text(S.reposPullRequests, style: Theme.of(context).textTheme.titleLarge),
            if (snapshot.pullRequests.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(S.reposNoPullRequests),
              ),
            for (final pullRequest in snapshot.pullRequests)
              Card(
                child: ListTile(
                  onTap: () => _showPullRequest(pullRequest),
                  title: Text('#${pullRequest.number} · ${pullRequest.title}'),
                  subtitle: Text(
                    '${pullRequest.baseBranch} ← ${pullRequest.headBranch} · ${pullRequest.author}',
                    textDirection: TextDirection.ltr,
                  ),
                  trailing: Chip(label: Text(_stateLabel(pullRequest.state))),
                ),
              ),
            if (snapshot.pullRequestPageInfo.hasNextPage &&
                snapshot.pullRequestPageInfo.endCursor != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: _loadingPullRequests ? null : _loadMorePullRequests,
                  child: Text(
                    _loadingPullRequests
                        ? S.reposDetailsLoading
                        : S.reposLoadMorePullRequests,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
).hasMatch(name)) {
      setState(() {
        _error = S.enterRepository;
        _snapshot = null;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _snapshot = null;
    });
    try {
      if (persist) await widget.settings.setRepository(name);
      final result = await _repository.load(name);
      if (mounted) setState(() => _snapshot = result);
    } catch (error) {
      if (mounted) setState(() => _error = _errorText(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadMoreBranches() async {
    final snapshot = _snapshot;
    final cursor = snapshot?.branchPageInfo.endCursor;
    if (snapshot == null || cursor == null || _loadingBranches) return;
    setState(() => _loadingBranches = true);
    try {
      final page = await _repository.loadMoreBranches(
        snapshot.repository,
        cursor: cursor,
      );
      if (!mounted) return;
      setState(() {
        _snapshot = snapshot.copyWith(
          branches: [...snapshot.branches, ...page.branches],
          branchPageInfo: page.pageInfo,
        );
      });
    } catch (error) {
      if (mounted) setState(() => _error = _errorText(error));
    } finally {
      if (mounted) setState(() => _loadingBranches = false);
    }
  }

  Future<void> _loadMorePullRequests() async {
    final snapshot = _snapshot;
    final cursor = snapshot?.pullRequestPageInfo.endCursor;
    if (snapshot == null || cursor == null || _loadingPullRequests) return;
    setState(() => _loadingPullRequests = true);
    try {
      final page = await _repository.loadMorePullRequests(
        snapshot.repository,
        cursor: cursor,
      );
      if (!mounted) return;
      setState(() {
        _snapshot = snapshot.copyWith(
          pullRequests: [...snapshot.pullRequests, ...page.pullRequests],
          pullRequestPageInfo: page.pageInfo,
        );
      });
    } catch (error) {
      if (mounted) setState(() => _error = _errorText(error));
    } finally {
      if (mounted) setState(() => _loadingPullRequests = false);
    }
  }

  String _errorText(Object error) {
    if (error is GitHubApiException) {
      if (error.statusCode == 0) {
        return error.message.startsWith('Add a GitHub token')
            ? S.inboxNoToken
            : S.githubNetworkError;
      }
      if (error.statusCode == 401) return S.githubUnauthorized;
      if (error.statusCode == 403) {
        return error.isRateLimit ? S.githubRateLimited : S.githubForbidden;
      }
      if (error.statusCode == 404) return S.githubNotFound;
      if (error.statusCode == 429) return S.githubRateLimited;
      if (error.statusCode == 200) return S.reposBadResponse;
    }
    if (error is FormatException) return S.reposBadResponse;
    return S.reposUnknownError;
  }

  Future<void> _open(Uri? uri) async {
    if (uri == null) return;
    try {
      final opened = await widget.links.launch(uri);
      if (!opened && mounted) _showMessage(S.githubNetworkError);
    } catch (_) {
      if (mounted) _showMessage(S.githubNetworkError);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _showPullRequest(RepositoryPullRequest summary) {
    final snapshot = _snapshot;
    if (snapshot == null) return;
    final future = _repository.readPullRequest(
      snapshot.repository,
      number: summary.number,
    );
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: FutureBuilder<RepositoryPullRequest>(
          future: future,
          builder: (context, result) {
            if (result.connectionState != ConnectionState.done) {
              return Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 12),
                    Text(S.reposDetailsLoading),
                  ],
                ),
              );
            }
            if (result.hasError || !result.hasData) {
              final message = result.error == null
                  ? S.reposDetailsFailed
                  : _errorText(result.error!);
              return Padding(
                padding: const EdgeInsets.all(24),
                child: Text(message),
              );
            }
            final pullRequest = result.data!;
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '#${pullRequest.number} · ${pullRequest.title}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      Chip(label: Text(_stateLabel(pullRequest.state))),
                      if (pullRequest.isDraft) Chip(label: Text(S.reposDraft)),
                    ],
                  ),
                  _detail(S.reposAuthor, pullRequest.author),
                  _detail(S.reposBase, pullRequest.baseBranch),
                  _detail(S.reposHead, pullRequest.headBranch),
                  _detail(
                    S.reposUpdated,
                    pullRequest.updatedAt?.toUtc().toIso8601String() ?? '',
                  ),
                  if (pullRequest.url != null)
                    OutlinedButton.icon(
                      onPressed: () => _open(pullRequest.url),
                      icon: const Icon(Icons.open_in_new),
                      label: Text(S.reposOpenOnGithub),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _detail(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 3),
            SelectableText(value.isEmpty ? S.notAvailable : value),
          ],
        ),
      );

  String _stateLabel(PullRequestState state) {
    switch (state) {
      case PullRequestState.open:
        return S.reposStateOpen;
      case PullRequestState.closed:
        return S.reposStateClosed;
      case PullRequestState.merged:
        return S.reposStateMerged;
      case PullRequestState.unknown:
        return S.reposStateUnknown;
    }
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = _snapshot;
    return RefreshIndicator(
      onRefresh: () => _load(_repositoryController.text, persist: false),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Text(S.reposIntro, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 12),
          TextField(
            controller: _repositoryController,
            textDirection: TextDirection.ltr,
            autocorrect: false,
            decoration: InputDecoration(
              labelText: S.repositoryOwnerName,
              hintText: 'owner/repository',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                tooltip: S.reposLoad,
                onPressed: _loading ? null : () => _load(_repositoryController.text),
                icon: const Icon(Icons.sync),
              ),
            ),
            onSubmitted: (value) => _load(value),
          ),
          if (_loading) const LinearProgressIndicator(),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          if (snapshot == null && !_loading && _error == null)
            Padding(
              padding: const EdgeInsets.only(top: 28),
              child: Text(S.reposNoRepository),
            ),
          if (snapshot != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      snapshot.repository,
                      textDirection: TextDirection.ltr,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    if (snapshot.description.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(snapshot.description),
                    ],
                    const SizedBox(height: 8),
                    _detail(S.reposDefaultBranch, snapshot.defaultBranch),
                    if (snapshot.url != null)
                      TextButton.icon(
                        onPressed: () => _open(snapshot.url),
                        icon: const Icon(Icons.open_in_new),
                        label: Text(S.reposOpenOnGithub),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(S.reposBranches, style: Theme.of(context).textTheme.titleLarge),
            if (snapshot.branches.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(S.reposNoBranches),
              ),
            for (final branch in snapshot.branches)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.call_split),
                  title: Text(branch.name, textDirection: TextDirection.ltr),
                  subtitle: Text(
                    branch.commit == null
                        ? S.notAvailable
                        : [
                            branch.commit!.message,
                            branch.commit!.sha,
                            branch.commit!.author,
                            branch.commit!.committedAt?.toUtc().toIso8601String() ?? '',
                          ].where((value) => value.isNotEmpty).join('\n'),
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: branch.commit?.url == null
                      ? null
                      : IconButton(
                          tooltip: S.reposBranchCommit,
                          onPressed: () => _open(branch.commit?.url),
                          icon: const Icon(Icons.open_in_new),
                        ),
                ),
              ),
            if (snapshot.branchPageInfo.hasNextPage &&
                snapshot.branchPageInfo.endCursor != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: _loadingBranches ? null : _loadMoreBranches,
                  child: Text(
                    _loadingBranches ? S.reposDetailsLoading : S.reposLoadMoreBranches,
                  ),
                ),
              ),
            const Divider(height: 32),
            Text(S.reposPullRequests, style: Theme.of(context).textTheme.titleLarge),
            if (snapshot.pullRequests.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(S.reposNoPullRequests),
              ),
            for (final pullRequest in snapshot.pullRequests)
              Card(
                child: ListTile(
                  onTap: () => _showPullRequest(pullRequest),
                  title: Text('#${pullRequest.number} · ${pullRequest.title}'),
                  subtitle: Text(
                    '${pullRequest.baseBranch} ← ${pullRequest.headBranch} · ${pullRequest.author}',
                    textDirection: TextDirection.ltr,
                  ),
                  trailing: Chip(label: Text(_stateLabel(pullRequest.state))),
                ),
              ),
            if (snapshot.pullRequestPageInfo.hasNextPage &&
                snapshot.pullRequestPageInfo.endCursor != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: _loadingPullRequests ? null : _loadMorePullRequests,
                  child: Text(
                    _loadingPullRequests
                        ? S.reposDetailsLoading
                        : S.reposLoadMorePullRequests,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
