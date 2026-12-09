/// Reads the real Actions data of the selected repository: the workflow runs, the jobs of one
/// run and the artifacts of one run.
///
/// Only REST GET endpoints are used. Nothing here writes, dispatches, reruns or cancels.
library;

import 'dart:convert';

import '../../domain/github/github_errors.dart';
import '../github/github_client.dart';
import 'actions_cache.dart';
import 'actions_models.dart';

class ActionsRepository {
  ActionsRepository({required GitHubClient client, required ActionsCache cache})
      : _client = client,
        _cache = cache;

  static const int _runsPerPage = 30;

  final GitHubClient _client;
  final ActionsCache _cache;

  String _cacheKey(String repository) =>
      'control_room.ci.runs.v1.' + repository.toLowerCase();

  /// The workflow runs of the repository. The last successful read is cached, so the screen can
  /// show real data even when the network is down; the cached copy is then marked as cached.
  Future<CiRunsSnapshot> loadRuns(String repository, {bool forceRefresh = false}) async {
    final normalized = repository.trim();
    if (!RegExp(r'^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$').hasMatch(normalized)) {
      throw const FormatException('Repository must use owner/name format.');
    }
    if (!forceRefresh) {
      final cached = await _readCache(normalized);
      if (cached != null) return cached;
    }
    try {
      final fresh = await _fetchRuns(normalized);
      await _writeCache(normalized, fresh);
      return fresh;
    } catch (error) {
      // A permission or rate-limit answer is the truth: it is shown as an error, not hidden
      // behind an old copy. Only a network failure falls back to the cached snapshot.
      if (!_isRecoverableOffline(error)) rethrow;
      final cached = await _readCache(normalized);
      if (cached != null) {
        return CiRunsSnapshot(
          repository: cached.repository,
          runs: cached.runs,
          fetchedAt: cached.fetchedAt,
          isCached: true,
          warning: error.toString(),
        );
      }
      rethrow;
    }
  }

  /// The jobs of one run, read only when the run is opened.
  Future<List<WorkflowJob>> loadJobs(String repository, int runId) async {
    final response = await _client.getRest(
      '/repos/' + repository + '/actions/runs/' + runId.toString() + '/jobs',
      queryParameters: const {'per_page': '100'},
    );
    final data = response.data;
    if (data is! Map<String, dynamic> || data['jobs'] is! List) {
      throw const FormatException('GitHub did not return the jobs of this run.');
    }
    final jobs = <WorkflowJob>[];
    for (final entry in data['jobs'] as List) {
      final job = WorkflowJob.fromJson(entry);
      if (job != null) jobs.add(job);
    }
    return jobs;
  }

  /// The artifacts of one run, read only when the run is opened.
  Future<List<RunArtifact>> loadArtifacts(String repository, int runId) async {
    final response = await _client.getRest(
      '/repos/' + repository + '/actions/runs/' + runId.toString() + '/artifacts',
      queryParameters: const {'per_page': '100'},
    );
    final data = response.data;
    if (data is! Map<String, dynamic> || data['artifacts'] is! List) {
      throw const FormatException('GitHub did not return the artifacts of this run.');
    }
    final artifacts = <RunArtifact>[];
    for (final entry in data['artifacts'] as List) {
      final artifact = RunArtifact.fromJson(entry);
      if (artifact == null) continue;
      // An artifact must belong to the run that was asked for.
      if (artifact.workflowRunId != null && artifact.workflowRunId != runId) continue;
      artifacts.add(artifact);
    }
    return artifacts;
  }

  /// True when the failure is a lost connection and the cached copy is still useful.
  /// Permission, rate-limit and not-found answers are never hidden behind old data.
  bool _isRecoverableOffline(Object error) {
    if (error is GitHubApiException) {
      return error.statusCode == 0 &&
          error.message.startsWith('Could not reach GitHub.');
    }
    return false;
  }

  Future<CiRunsSnapshot> _fetchRuns(String repository) async {
    final response = await _client.getRest(
      '/repos/' + repository + '/actions/runs',
      queryParameters: <String, String>{'per_page': _runsPerPage.toString()},
    );
    final data = response.data;
    if (data is! Map<String, dynamic> || data['workflow_runs'] is! List) {
      throw const FormatException('GitHub did not return the workflow runs.');
    }
    final runs = <WorkflowRun>[];
    for (final entry in data['workflow_runs'] as List) {
      final run = WorkflowRun.fromJson(entry);
      if (run != null) runs.add(run);
    }
    return CiRunsSnapshot(
      repository: repository,
      runs: runs,
      fetchedAt: DateTime.now().toUtc(),
    );
  }

  Future<CiRunsSnapshot?> _readCache(String repository) async {
    final raw = await _cache.read(_cacheKey(repository));
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final rawRuns = decoded['runs'];
      if (rawRuns is! List) return null;
      final runs = <WorkflowRun>[];
      for (final entry in rawRuns) {
        final run = WorkflowRun.fromJson(entry);
        if (run != null) runs.add(run);
      }
      final fetchedAt = DateTime.tryParse('${decoded['fetched_at']}');
      return CiRunsSnapshot(
        repository: repository,
        runs: runs,
        fetchedAt: fetchedAt ?? DateTime.now().toUtc(),
        isCached: true,
      );
    } on FormatException {
      return null;
    }
  }

  Future<void> _writeCache(String repository, CiRunsSnapshot snapshot) async {
    final payload = jsonEncode({
      'fetched_at': snapshot.fetchedAt.toIso8601String(),
      'runs': snapshot.runs
          .map((run) => {
            'id': run.id,
            'name': run.name,
            'status': run.status.name,
            'conclusion': run.conclusion.name,
            'event': run.event,
            'head_branch': run.headBranch,
            'head_sha': run.headSha,
            'run_number': run.runNumber,
            'workflow_id': run.workflowId,
            'display_title': run.displayTitle,
            'html_url': run.htmlUrl?.toString(),
            'created_at': run.createdAt?.toIso8601String(),
            'updated_at': run.updatedAt?.toIso8601String(),
            'run_started_at': run.runStartedAt?.toIso8601String(),
          })
          .toList(),
    });
    await _cache.write(_cacheKey(repository), payload);
  }
}