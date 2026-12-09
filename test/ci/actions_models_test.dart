import 'package:control_room/data/actions/actions_models.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _runJson({
  String status = 'completed',
  Object? conclusion = 'success',
}) {
  return <String, dynamic>{
    'id': 4242,
    'name': 'Build APK',
    'status': status,
    'conclusion': conclusion,
    'event': 'push',
    'head_branch': 'agent/seatC/T-05',
    'head_sha': 'fc851ac8cd99df57237b17263cb63b20e38545dd',
    'run_number': 17,
    'workflow_id': 9,
    'display_title': 'Fix the CI screen',
    'html_url': 'https://github.com/moamenessamseja-web/control-room/actions/runs/4242',
    'created_at': '2026-12-09T10:00:00Z',
    'updated_at': '2026-12-09T10:05:00Z',
    'run_started_at': '2026-12-09T10:00:30Z',
  };
}

void main() {
  group('RunStatus', () {
    test('reads the statuses GitHub sends', () {
      expect(RunStatus.parse('queued'), RunStatus.queued);
      expect(RunStatus.parse('in_progress'), RunStatus.inProgress);
      expect(RunStatus.parse('completed'), RunStatus.completed);
      expect(RunStatus.parse('waiting'), RunStatus.waiting);
      expect(RunStatus.parse('requested'), RunStatus.requested);
      expect(RunStatus.parse('pending'), RunStatus.requested);
    });

    test('does not guess a status it does not know', () {
      expect(RunStatus.parse('teleporting'), RunStatus.unknown);
      expect(RunStatus.parse(null), RunStatus.unknown);
      expect(RunStatus.parse(42), RunStatus.unknown);
    });

    test('only a completed run is finished', () {
      expect(RunStatus.completed.isFinished, isTrue);
      expect(RunStatus.inProgress.isFinished, isFalse);
      expect(RunStatus.queued.isFinished, isFalse);
      expect(RunStatus.unknown.isFinished, isFalse);
    });
  });

  group('RunConclusion', () {
    test('reads the conclusions GitHub sends', () {
      expect(RunConclusion.parse('success'), RunConclusion.success);
      expect(RunConclusion.parse('failure'), RunConclusion.failure);
      expect(RunConclusion.parse('cancelled'), RunConclusion.cancelled);
      expect(RunConclusion.parse('canceled'), RunConclusion.cancelled);
      expect(RunConclusion.parse('skipped'), RunConclusion.skipped);
      expect(RunConclusion.parse('timed_out'), RunConclusion.timedOut);
      expect(RunConclusion.parse('action_required'), RunConclusion.actionRequired);
      expect(RunConclusion.parse('neutral'), RunConclusion.neutral);
      expect(RunConclusion.parse('stale'), RunConclusion.stale);
    });

    test('an unknown conclusion is not a success', () {
      expect(RunConclusion.parse('whatever'), RunConclusion.unknown);
      expect(RunConclusion.unknown.isFailure, isFalse);
      expect(RunConclusion.success.isFailure, isFalse);
      expect(RunConclusion.failure.isFailure, isTrue);
      expect(RunConclusion.timedOut.isFailure, isTrue);
    });
  });

  group('WorkflowRun', () {
    test('reads the real fields of a run', () {
      final run = WorkflowRun.fromJson(_runJson());

      expect(run, isNotNull);
      expect(run!.id, 4242);
      expect(run.name, 'Build APK');
      expect(run.status, RunStatus.completed);
      expect(run.conclusion, RunConclusion.success);
      expect(run.event, 'push');
      expect(run.headBranch, 'agent/seatC/T-05');
      expect(run.runNumber, 17);
      expect(run.workflowId, 9);
      expect(run.htmlUrl.toString(),
          'https://github.com/moamenessamseja-web/control-room/actions/runs/4242');
      expect(run.createdAt, isNotNull);
      expect(run.shortSha, 'fc851ac');
    });

    test('keeps the status and the conclusion as two separate facts', () {
      final running = WorkflowRun.fromJson(
        _runJson(status: 'in_progress', conclusion: null),
      );
      expect(running!.status, RunStatus.inProgress);
      expect(running.conclusion, RunConclusion.unknown);
      expect(running.status.isFinished, isFalse);
    });

    test('skips a malformed entry instead of inventing a run', () {
      expect(WorkflowRun.fromJson(<String, dynamic>{'name': 'no id'}), isNull);
      expect(WorkflowRun.fromJson(<String, dynamic>{'id': 1}), isNull);
      expect(WorkflowRun.fromJson('not a map'), isNull);
      expect(WorkflowRun.fromJson(null), isNull);
    });
  });

  group('WorkflowJob', () {
    test('reads the steps of a job and skips a broken one', () {
      final job = WorkflowJob.fromJson(<String, dynamic>{
        'id': 7,
        'name': 'build',
        'status': 'completed',
        'conclusion': 'failure',
        'html_url': 'https://github.com/o/r/actions/runs/1/job/7',
        'steps': <dynamic>[
          <String, dynamic>{
            'name': 'Set up JDK',
            'number': 1,
            'status': 'completed',
            'conclusion': 'success',
          },
          'broken step',
          <String, dynamic>{
            'name': 'Build APK',
            'number': 3,
            'status': 'completed',
            'conclusion': 'success',
          },
        ],
      });

      expect(job!.id, 7);
      expect(job.status, RunStatus.completed);
      expect(job.conclusion, RunConclusion.failure);
      expect(job.steps, hasLength(2));
      expect(job.steps.first.name, 'Set up JDK');
      expect(job.steps.last.number, 3);
    });

    test('skips a malformed job', () {
      expect(WorkflowJob.fromJson(<String, dynamic>{'id': 7}), isNull);
      expect(WorkflowJob.fromJson(7), isNull);
    });
  });

  group('RunArtifact', () {
    test('reads the run it belongs to and the expiry', () {
      final artifact = RunArtifact.fromJson(<String, dynamic>{
        'id': 99,
        'name': 'app-release.apk',
        'size_in_bytes': 2048,
        'expired': false,
        'workflow_run': <String, dynamic>{'id': 4242},
        'created_at': '2026-12-09T10:02:00Z',
        'expires_at': '2026-12-16T10:02:00Z',
        'archive_download_url':
            'https://api.github.com/repos/o/r/actions/artifacts/99/zip',
      });

      expect(artifact!.id, 99);
      expect(artifact.workflowRunId, 4242);
      expect(artifact.expired, isFalse);
      expect(artifact.expiresAt, isNotNull);
      expect(artifact.archiveDownloadUrl!.host, 'api.github.com');
      expect(artifact.sizeLabel, '2.0 KB');
    });

    test('an expired artifact says so', () {
      final artifact = RunArtifact.fromJson(<String, dynamic>{
        'id': 99,
        'name': 'old.apk',
        'size_in_bytes': 10,
        'expired': true,
      });
      expect(artifact!.expired, isTrue);
    });

    test('skips a malformed artifact', () {
      expect(RunArtifact.fromJson(<String, dynamic>{'name': 'x'}), isNull);
    });
  });

  group('CiRunsSnapshot', () {
    test('keeps the moment it was read and where it came from', () {
      final snapshot = CiRunsSnapshot(
        repository: 'o/r',
        runs: const <WorkflowRun>[],
        fetchedAt: DateTime.utc(2026, 12, 9, 10),
      );
      expect(snapshot.isCached, isFalse);
      expect(snapshot.warning, isNull);
      expect(snapshot.runs, isEmpty);
    });
  });
}
