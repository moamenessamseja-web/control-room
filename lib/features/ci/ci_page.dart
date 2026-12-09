import 'package:flutter/material.dart';

import '../../data/actions/actions_cache.dart';
import '../../data/actions/actions_models.dart';
import '../../data/actions/actions_repository.dart';
import '../../data/actions/artifact_downloader.dart';
import '../../data/github/github_client.dart';
import '../../data/settings.dart';
import '../../domain/handoff/seat_launch.dart';
import '../../ui/strings.dart';
import 'ci_controller.dart';

/// The CI & Builds screen: the real workflow runs of the selected repository, their jobs, their
/// artifacts, and the honest result of downloading one artifact.
class CiPage extends StatefulWidget {
  const CiPage({
    super.key,
    required this.settings,
    required this.client,
    required this.cache,
    required this.downloader,
    required this.links,
  });

  final AppSettings settings;
  final GitHubClient client;
  final ActionsCache cache;
  final ArtifactDownloader downloader;
  final ExternalLinkLauncher links;

  @override
  State<CiPage> createState() => _CiPageState();
}

class _CiPageState extends State<CiPage> {
  late final CiController _controller;
  String? _lastRepository;

  @override
  void initState() {
    super.initState();
    _controller = CiController(
      repository: ActionsRepository(client: widget.client, cache: widget.cache),
      cache: widget.cache,
      downloader: widget.downloader,
      repositoryName: () => widget.settings.repository,
    );
    _lastRepository = widget.settings.repository;
    widget.settings.addListener(_onSettingsChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _controller.load();
    });
  }

  @override
  void dispose() {
    widget.settings.removeListener(_onSettingsChanged);
    _controller.dispose();
    super.dispose();
  }

  /// A different repository means different data: the list is fetched again, without waiting
  /// for the refresh window.
  void _onSettingsChanged() {
    if (widget.settings.repository == _lastRepository) return;
    _lastRepository = widget.settings.repository;
    _controller.load(manual: true);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final controller = _controller;
        return RefreshIndicator(
          onRefresh: () => controller.load(manual: true),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 32),
            children: [
              _intro(context),
              if (controller.isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: CircularProgressIndicator()),
                ),
              // The missing repository is its own state: one message, not two.
              if (controller.error != CiErrorKind.none &&
                  controller.error != CiErrorKind.noRepository)
                _errorCard(context, controller.error),
              if (controller.warning != null || controller.snapshot?.isCached == true)
                _warningCard(context),
              if (controller.error == CiErrorKind.noRepository)
                _hintCard(context, S.ciNoRepository),
              if (controller.snapshot != null &&
                  !controller.hasRuns &&
                  controller.error == CiErrorKind.none)
                _hintCard(context, S.ciRunsEmpty),
              if (controller.hasRuns)
                for (final run in controller.snapshot!.runs)
                  _runCard(context, run),
            ],
          ),
        );
      },
    );
  }

  Widget _intro(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        S.ciIntro,
        style: theme.textTheme.bodyMedium,
      ),
    );
  }

  Widget _hintCard(BuildContext context, String text) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(text, style: theme.textTheme.bodyMedium),
      ),
    );
  }

  Widget _errorCard(BuildContext context, CiErrorKind kind) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _errorText(kind),
              style: theme.textTheme.bodyMedium,
            ),
            if (kind == CiErrorKind.forbidden) ...[
              const SizedBox(height: 6),
              Text(
                S.githubTokenExplanation,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// The cached copy is shown with an honest banner: the data is real but old.
  Widget _warningCard(BuildContext context) {
    final theme = Theme.of(context);
    final snapshot = _controller.snapshot;
    final stamp = snapshot == null ? '' : _date(snapshot.fetchedAt);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              S.ciCachedWarningText(stamp),
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 4),
            if (_controller.warning != null)
              Text(S.refreshFailedUsingCache, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }

  Widget _runCard(BuildContext context, WorkflowRun run) {
    final isOpen = _controller.openRun?.id == run.id;
    return Card(
      child: Column(
        children: [
          ListTile(
            title: Text(run.name),
            subtitle: Text(
              run.headBranch.isEmpty ? run.shortSha : run.headBranch + ' · ' + run.shortSha,
            ),
            trailing: _statusChip(context, run),
            onTap: () {
              if (isOpen) {
                _controller.closeRun();
              } else {
                _controller.selectRun(run);
              }
            },
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                _fact(context, S.ciEvent, run.event),
                _fact(context, S.ciRunNumber, run.runNumber.toString()),
                _fact(context, S.commit, run.shortSha),
                if (run.htmlUrl != null)
                  TextButton.icon(
                    onPressed: () => widget.links.launch(run.htmlUrl!),
                    icon: const Icon(Icons.open_in_new, size: 18),
                    label: Text(S.ciOpenOnGithub),
                  ),
              ],
            ),
          ),
          if (isOpen) _details(context, run),
        ],
      ),
    );
  }

  Widget _fact(BuildContext context, String label, String value) {
    final theme = Theme.of(context);
    if (value.isEmpty) return const SizedBox.shrink();
    return Text(
      label + ': ' + value,
      style: theme.textTheme.bodySmall,
    );
  }

  Widget _details(BuildContext context, WorkflowRun run) {
    final theme = Theme.of(context);
    if (_controller.isDetailsLoading) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_controller.detailsError != CiErrorKind.none) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Text(
          S.ciDetailsFailed + ' ' + _errorText(_controller.detailsError),
          style: theme.textTheme.bodySmall,
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(S.ciJobs, style: theme.textTheme.titleSmall),
          if (_controller.jobs.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(S.ciNoJobs, style: theme.textTheme.bodySmall),
            ),
          for (final job in _controller.jobs) _jobTile(context, job),
          const SizedBox(height: 12),
          Text(S.ciArtifacts, style: theme.textTheme.titleSmall),
          if (_controller.artifacts.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(S.ciNoArtifacts, style: theme.textTheme.bodySmall),
            ),
          for (final artifact in _controller.artifacts)
            _artifactTile(context, artifact, run),
          _downloadResult(context),
        ],
      ),
    );
  }

  Widget _jobTile(BuildContext context, WorkflowJob job) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(job.name, style: theme.textTheme.bodyMedium)),
              _jobChip(context, job),
              if (job.htmlUrl != null)
                IconButton(
                  tooltip: S.ciLogs,
                  icon: const Icon(Icons.article_outlined),
                  onPressed: () => widget.links.launch(job.htmlUrl!),
                ),
            ],
          ),
          for (final step in job.steps)
            Padding(
              padding: const EdgeInsets.only(top: 4, right: 8),
              child: Text(
                step.number.toString() + '. ' + step.name,
                style: theme.textTheme.bodySmall,
              ),
            ),
        ],
      ),
    );
  }

  Widget _artifactTile(
    BuildContext context,
    RunArtifact artifact,
    WorkflowRun run,
  ) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(artifact.name, style: theme.textTheme.bodyMedium)),
              if (artifact.expired)
                Chip(label: Text(S.ciArtifactExpired)),
            ],
          ),
          Text(
            S.ciSize + ': ' + artifact.sizeLabel,
            style: theme.textTheme.bodySmall,
          ),
          if (artifact.expiresAt != null)
            Text(
              S.ciExpiresAt + ': ' + _date(artifact.expiresAt),
              style: theme.textTheme.bodySmall,
            ),
          Wrap(
            spacing: 8,
            children: [
              FilledButton.tonal(
                onPressed: artifact.expired || _controller.isDownloading
                    ? null
                    : () => _controller.downloadArtifact(artifact),
                child: Text(
                  _controller.isDownloading ? S.ciDownloading : S.ciDownload,
                ),
              ),
              if (run.htmlUrl != null)
                TextButton.icon(
                  onPressed: () => widget.links.launch(run.htmlUrl!),
                  icon: const Icon(Icons.open_in_new, size: 18),
                  label: Text(S.ciOpenOnGithub),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _downloadResult(BuildContext context) {
    final theme = Theme.of(context);
    final outcome = _controller.downloadOutcome;
    if (outcome == null) return const SizedBox.shrink();
    final success = outcome.success;
    final message = success
        ? S.ciDownloadSucceededText(
            outcome.localPath ?? '',
            _bytesLabel(outcome.byteCount ?? 0),
          )
        : S.ciDownloadFailed + ' ' + _downloadFailureText(outcome.failure);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message,
            style: success
                ? theme.textTheme.bodyMedium
                : theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.error,
                  ),
          ),
          if (success && outcome.localPath != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: FilledButton.tonalIcon(
                onPressed: () => _shareArtifact(context),
                icon: const Icon(Icons.share_outlined),
                label: Text(S.ciShareDownloaded),
              ),
            ),
          if (!success && outcome.manualUrl != null)
            Text(S.ciDownloadManualHint, style: theme.textTheme.bodySmall),
          if (!success && outcome.manualUrl != null)
            TextButton.icon(
              onPressed: () => widget.links.launch(outcome.manualUrl!),
              icon: const Icon(Icons.open_in_new, size: 18),
              label: Text(S.ciOpenOnGithub),
            ),
        ],
      ),
    );
  }

  Future<void> _shareArtifact(BuildContext context) async {
    final shared = await _controller.shareDownloadedArtifact();
    if (!context.mounted) return;
    if (!shared) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(S.ciShareFailed)),
      );
    }
  }

  Widget _statusChip(BuildContext context, WorkflowRun run) {
    final theme = Theme.of(context);
    final label = run.status.isFinished
        ? _conclusionText(run.conclusion)
        : _statusText(run.status);
    return Chip(
      label: Text(label),
      backgroundColor: _runColor(context, run),
      labelStyle: theme.textTheme.labelSmall,
    );
  }

  Widget _jobChip(BuildContext context, WorkflowJob job) {
    final theme = Theme.of(context);
    final label = job.status.isFinished
        ? _conclusionText(job.conclusion)
        : _statusText(job.status);
    return Chip(
      label: Text(label),
      backgroundColor: _jobColor(context, job),
      labelStyle: theme.textTheme.labelSmall,
    );
  }

  Color _runColor(BuildContext context, WorkflowRun run) {
    final scheme = Theme.of(context).colorScheme;
    if (!run.status.isFinished) {
      return run.status == RunStatus.unknown ? scheme.surfaceContainerHighest : scheme.secondaryContainer;
    }
    switch (run.conclusion) {
      case RunConclusion.success:
        return scheme.primaryContainer;
      case RunConclusion.failure:
      case RunConclusion.timedOut:
      case RunConclusion.actionRequired:
      case RunConclusion.stale:
        return scheme.errorContainer;
      case RunConclusion.neutral:
      case RunConclusion.cancelled:
      case RunConclusion.skipped:
        return scheme.surfaceContainerHighest;
      case RunConclusion.unknown:
        return scheme.surfaceContainerHighest;
    }
  }

  Color _jobColor(BuildContext context, WorkflowJob job) {
    final scheme = Theme.of(context).colorScheme;
    if (!job.status.isFinished) {
      return job.status == RunStatus.unknown ? scheme.surfaceContainerHighest : scheme.secondaryContainer;
    }
    switch (job.conclusion) {
      case RunConclusion.success:
        return scheme.primaryContainer;
      case RunConclusion.failure:
      case RunConclusion.timedOut:
      case RunConclusion.actionRequired:
      case RunConclusion.stale:
        return scheme.errorContainer;
      case RunConclusion.neutral:
      case RunConclusion.cancelled:
      case RunConclusion.skipped:
        return scheme.surfaceContainerHighest;
      case RunConclusion.unknown:
        return scheme.surfaceContainerHighest;
    }
  }

  String _statusText(RunStatus status) {
    switch (status) {
      case RunStatus.queued:
        return S.ciStatusQueued;
      case RunStatus.inProgress:
        return S.ciStatusInProgress;
      case RunStatus.completed:
        return S.ciStatusCompleted;
      case RunStatus.waiting:
        return S.ciStatusWaiting;
      case RunStatus.requested:
        return S.ciStatusRequested;
      case RunStatus.pending:
        return S.ciStatusRequested;
      case RunStatus.unknown:
        return S.ciStatusUnknown;
    }
  }

  String _conclusionText(RunConclusion conclusion) {
    switch (conclusion) {
      case RunConclusion.success:
        return S.ciConclusionSuccess;
      case RunConclusion.failure:
        return S.ciConclusionFailure;
      case RunConclusion.neutral:
        return S.ciConclusionNeutral;
      case RunConclusion.cancelled:
        return S.ciConclusionCancelled;
      case RunConclusion.skipped:
        return S.ciConclusionSkipped;
      case RunConclusion.timedOut:
        return S.ciConclusionTimedOut;
      case RunConclusion.actionRequired:
        return S.ciConclusionActionRequired;
      case RunConclusion.stale:
        return S.ciConclusionStale;
      case RunConclusion.unknown:
        return S.ciConclusionUnknown;
    }
  }

  String _errorText(CiErrorKind kind) {
    switch (kind) {
      case CiErrorKind.none:
        return '';
      case CiErrorKind.noRepository:
        return S.ciNoRepository;
      case CiErrorKind.noToken:
        return S.ciNoToken;
      case CiErrorKind.unauthorized:
        return S.githubUnauthorized;
      case CiErrorKind.forbidden:
        return S.githubForbidden;
      case CiErrorKind.rateLimited:
        return S.githubRateLimited;
      case CiErrorKind.notFound:
        return S.githubNotFound;
      case CiErrorKind.network:
        return S.githubNetworkError;
      case CiErrorKind.format:
        return S.ciBadResponse;
      case CiErrorKind.unknown:
        return S.connectionFailed;
    }
  }

  String _downloadFailureText(String? reason) {
    switch (reason) {
      case 'expired':
        return S.ciDownloadExpired;
      case 'unsafe_redirect':
        return S.ciDownloadUnsafeRedirect;
      case 'write_failed':
        return S.ciDownloadWriteFailed;
      case 'no_token':
        return S.ciDownloadNoToken;
      case 'network':
        return S.ciDownloadNetwork;
      case 'invalid_url':
        return S.ciDownloadInvalidUrl;
      case 'empty_file':
        return S.ciDownloadEmptyFile;
      case 'unauthorized':
        return S.githubUnauthorized;
      case 'forbidden':
        return S.githubForbidden;
      case 'not_found':
        return S.githubNotFound;
      case 'rate_limited':
        return S.githubRateLimited;
      default:
        return S.ciDownloadHttpError;
    }
  }

  String _date(DateTime? value) {
    if (value == null) return S.notAvailable;
    final local = value.toLocal().toString();
    return local.length > 16 ? local.substring(0, 16) : local;
  }

  String _bytesLabel(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}