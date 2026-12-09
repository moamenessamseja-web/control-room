/// Pure-Dart models for GitHub Actions: workflow runs, their jobs and their artifacts.
///
/// The wire values come from the REST API and are kept as they are: a run status and a run
/// conclusion are two different facts and are never collapsed into one field.
library;

/// The status of a run while it is still moving.
enum RunStatus {
  queued,
  inProgress,
  completed,
  waiting,
  requested,
  pending,
  unknown;

  static RunStatus parse(Object? value) {
    switch ((value ?? '').toString().trim().toLowerCase()) {
      case 'queued':
        return RunStatus.queued;
      case 'in_progress':
      case 'in-progress':
        return RunStatus.inProgress;
      case 'completed':
        return RunStatus.completed;
      case 'waiting':
        return RunStatus.waiting;
      case 'requested':
      case 'pending':
        return RunStatus.requested;
      default:
        return RunStatus.unknown;
    }
  }

  /// A run that is still moving has no conclusion yet.
  bool get isFinished => this == RunStatus.completed;
}

/// The verdict of a finished run. Null while the run is still moving.
enum RunConclusion {
  success,
  failure,
  neutral,
  cancelled,
  skipped,
  timedOut,
  actionRequired,
  stale,
  unknown;

  static RunConclusion parse(Object? value) {
    switch ((value ?? '').toString().trim().toLowerCase()) {
      case 'success':
        return RunConclusion.success;
      case 'failure':
        return RunConclusion.failure;
      case 'neutral':
        return RunConclusion.neutral;
      case 'cancelled':
      case 'canceled':
        return RunConclusion.cancelled;
      case 'skipped':
        return RunConclusion.skipped;
      case 'timed_out':
      case 'timed-out':
        return RunConclusion.timedOut;
      case 'action_required':
      case 'action-required':
        return RunConclusion.actionRequired;
      case 'stale':
        return RunConclusion.stale;
      default:
        return RunConclusion.unknown;
    }
  }

  /// The conclusions that mean the build did not produce a usable result.
  bool get isFailure =>
      this == RunConclusion.failure ||
      this == RunConclusion.timedOut ||
      this == RunConclusion.actionRequired ||
      this == RunConclusion.stale;
}

/// One workflow run of a repository.
class WorkflowRun {
  const WorkflowRun({
    required this.id,
    required this.name,
    required this.status,
    required this.conclusion,
    required this.event,
    required this.headBranch,
    required this.headSha,
    required this.runNumber,
    this.workflowId,
    this.displayTitle,
    this.htmlUrl,
    this.createdAt,
    this.updatedAt,
    this.runStartedAt,
  });

  final int id;
  final String name;
  final RunStatus status;
  final RunConclusion conclusion;
  final String event;
  final String headBranch;
  final String headSha;
  final int runNumber;
  final int? workflowId;
  final String? displayTitle;
  final Uri? htmlUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? runStartedAt;

  /// Parses one entry of the `workflow_runs` list. A malformed entry returns null: it is
  /// skipped, never turned into an invented run.
  static WorkflowRun? fromJson(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final id = raw['id'];
    final name = raw['name'];
    final headSha = raw['head_sha'];
    if (id is! int || name is! String || headSha is! String) return null;
    return WorkflowRun(
      id: id,
      name: name,
      status: RunStatus.parse(raw['status']),
      conclusion: RunConclusion.parse(raw['conclusion']),
      event: raw['event'] is String ? raw['event'] as String : '',
      headBranch: raw['head_branch'] is String ? raw['head_branch'] as String : '',
      headSha: headSha,
      runNumber: raw['run_number'] is int ? raw['run_number'] as int : 0,
      workflowId: raw['workflow_id'] is int ? raw['workflow_id'] as int : null,
      displayTitle: raw['display_title'] is String ? raw['display_title'] as String : null,
      htmlUrl: _uri(raw['html_url']),
      createdAt: _date(raw['created_at']),
      updatedAt: _date(raw['updated_at']),
      runStartedAt: _date(raw['run_started_at']),
    );
  }

  /// The short commit id, the way a developer reads it.
  String get shortSha =>
      headSha.length > 7 ? headSha.substring(0, 7) : headSha;
}

/// One step inside a job.
class WorkflowStep {
  const WorkflowStep({
    required this.name,
    required this.number,
    required this.status,
    required this.conclusion,
  });

  final String name;
  final int number;
  final RunStatus status;
  final RunConclusion conclusion;

  static WorkflowStep? fromJson(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final name = raw['name'];
    if (name is! String) return null;
    return WorkflowStep(
      name: name,
      number: raw['number'] is int ? raw['number'] as int : 0,
      status: RunStatus.parse(raw['status']),
      conclusion: RunConclusion.parse(raw['conclusion']),
    );
  }
}

/// One job of a workflow run.
class WorkflowJob {
  const WorkflowJob({
    required this.id,
    required this.name,
    required this.status,
    required this.conclusion,
    this.htmlUrl,
    this.startedAt,
    this.completedAt,
    this.steps = const <WorkflowStep>[],
  });

  final int id;
  final String name;
  final RunStatus status;
  final RunConclusion conclusion;
  final Uri? htmlUrl;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final List<WorkflowStep> steps;

  static WorkflowJob? fromJson(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final id = raw['id'];
    final name = raw['name'];
    if (id is! int || name is! String) return null;
    final steps = <WorkflowStep>[];
    final rawSteps = raw['steps'];
    if (rawSteps is List) {
      for (final entry in rawSteps) {
        final step = WorkflowStep.fromJson(entry);
        if (step != null) steps.add(step);
      }
    }
    return WorkflowJob(
      id: id,
      name: name,
      status: RunStatus.parse(raw['status']),
      conclusion: RunConclusion.parse(raw['conclusion']),
      htmlUrl: _uri(raw['html_url']),
      startedAt: _date(raw['started_at']),
      completedAt: _date(raw['completed_at']),
      steps: steps,
    );
  }
}

/// One artifact produced by a workflow run.
class RunArtifact {
  const RunArtifact({
    required this.id,
    required this.name,
    required this.sizeInBytes,
    required this.expired,
    this.workflowRunId,
    this.createdAt,
    this.expiresAt,
    this.archiveDownloadUrl,
  });

  final int id;
  final String name;
  final int sizeInBytes;
  final bool expired;
  final int? workflowRunId;
  final DateTime? createdAt;
  final DateTime? expiresAt;
  final Uri? archiveDownloadUrl;

  static RunArtifact? fromJson(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final id = raw['id'];
    final name = raw['name'];
    if (id is! int || name is! String) return null;
    return RunArtifact(
      id: id,
      name: name,
      sizeInBytes: raw['size_in_bytes'] is int ? raw['size_in_bytes'] as int : 0,
      expired: raw['expired'] == true,
      workflowRunId: raw['workflow_run'] is Map<String, dynamic>
          ? (raw['workflow_run'] as Map<String, dynamic>)['id'] as int?
          : null,
      createdAt: _date(raw['created_at']),
      expiresAt: _date(raw['expires_at']),
      archiveDownloadUrl: _uri(raw['archive_download_url']),
    );
  }

  /// A human readable size, without pretending to be more precise than it is.
  String get sizeLabel {
    if (sizeInBytes < 1024) return sizeInBytes.toString() + ' B';
    if (sizeInBytes < 1024 * 1024) {
      return (sizeInBytes / 1024).toStringAsFixed(1) + ' KB';
    }
    return (sizeInBytes / (1024 * 1024)).toStringAsFixed(1) + ' MB';
  }
}

/// The workflow runs of one repository, with the moment they were read and where they came from.
class CiRunsSnapshot {
  const CiRunsSnapshot({
    required this.repository,
    required this.runs,
    required this.fetchedAt,
    this.isCached = false,
    this.warning,
  });

  final String repository;
  final List<WorkflowRun> runs;
  final DateTime fetchedAt;
  final bool isCached;
  final String? warning;
}

Uri? _uri(Object? value) {
  if (value is! String || value.isEmpty) return null;
  return Uri.tryParse(value);
}

DateTime? _date(Object? value) {
  if (value is! String || value.isEmpty) return null;
  return DateTime.tryParse(value)?.toUtc();
}