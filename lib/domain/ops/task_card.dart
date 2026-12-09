/// Pure-Dart model for one .ops task card.
enum TaskCardState {
  todo, inProgress, waiting, blocked, done, unknown;

  static TaskCardState parse(Object? value) {
    switch ((value ?? '').toString().trim().toLowerCase()) {
      case 'todo':
      case 'to-do':
      case 'ready':
        return TaskCardState.todo;
      case 'in_progress':
      case 'in-progress':
        return TaskCardState.inProgress;
      case 'waiting':
        return TaskCardState.waiting;
      case 'blocked':
        return TaskCardState.blocked;
      case 'done':
        return TaskCardState.done;
      default:
        return TaskCardState.unknown;
    }
  }
}

enum TaskStatus {
  ready, inProgress, waiting, blocked, done, needsReview, unknown;

  String get wireValue {
    switch (this) {
      case TaskStatus.ready: return 'READY';
      case TaskStatus.inProgress: return 'IN PROGRESS';
      case TaskStatus.waiting: return 'WAITING';
      case TaskStatus.blocked: return 'BLOCKED';
      case TaskStatus.done: return 'DONE';
      case TaskStatus.needsReview: return 'NEEDS REVIEW';
      case TaskStatus.unknown: return 'UNKNOWN';
    }
  }
}

class TaskStatusResolution {
  const TaskStatusResolution({
    required this.status,
    required this.isInferred,
    required this.source,
  });

  final TaskStatus status;
  final bool isInferred;
  final String source;
}

/// A task card retains raw metadata; missing values are never silently invented.
class TaskCard {
  const TaskCard({
    required this.id,
    required this.title,
    required this.phase,
    required this.dependsOn,
    required this.seat,
    required this.lane,
    required this.frozen,
    required this.rawState,
    required this.pr,
    required this.headSha,
    required this.ci,
    required this.evidence,
    required this.resumeHint,
    required this.updated,
    required this.body,
    required this.fields,
  });

  final String id;
  final String title;
  final String phase;
  final List<String> dependsOn;
  final String seat;
  final List<String> lane;
  final List<String> frozen;
  final String rawState;
  final String pr;
  final String headSha;
  final String ci;
  final String evidence;
  final String resumeHint;
  final String updated;
  final String body;
  final Map<String, Object?> fields;

  TaskCardState get state => TaskCardState.parse(rawState);

  TaskStatusResolution resolveStatus({
    TaskStatus? ledgerStatus,
    Set<String> doneTaskIds = const <String>{},
  }) {
    // Explicit task-card state wins over a generated ledger that may be one workflow cycle behind.
    switch (state) {
      case TaskCardState.done:
        return const TaskStatusResolution(status: TaskStatus.done, isInferred: false, source: 'card');
      case TaskCardState.inProgress:
        return const TaskStatusResolution(status: TaskStatus.inProgress, isInferred: false, source: 'card');
      case TaskCardState.waiting:
        return const TaskStatusResolution(status: TaskStatus.waiting, isInferred: false, source: 'card');
      case TaskCardState.blocked:
        return const TaskStatusResolution(status: TaskStatus.blocked, isInferred: false, source: 'card');
      case TaskCardState.todo:
        if (ledgerStatus != null) {
          return TaskStatusResolution(status: ledgerStatus, isInferred: false, source: 'ledger');
        }
        if (!fields.containsKey('depends_on')) {
          return const TaskStatusResolution(status: TaskStatus.needsReview, isInferred: false, source: 'card');
        }
        final ready = dependsOn.every(doneTaskIds.contains);
        return TaskStatusResolution(
          status: ready ? TaskStatus.ready : TaskStatus.waiting,
          isInferred: true,
          source: 'dependencies',
        );
      case TaskCardState.unknown:
        if (ledgerStatus != null) {
          return TaskStatusResolution(
            status: ledgerStatus,
            isInferred: false,
            source: 'ledger',
          );
        }
        return const TaskStatusResolution(status: TaskStatus.unknown, isInferred: false, source: 'none');
    }
  }
}
