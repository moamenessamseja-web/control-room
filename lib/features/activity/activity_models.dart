enum ActivityEventKind { ledgerTask, seatFailure }

class ActivityEvent {
  const ActivityEvent({
    required this.id,
    required this.kind,
    required this.taskId,
    required this.title,
    required this.status,
    required this.seat,
    required this.dateLabel,
    required this.result,
    required this.sourceUrl,
    required this.sourceLabel,
  });

  final String id;
  final ActivityEventKind kind;
  final String taskId;
  final String title;
  final String status;
  final String seat;
  final String dateLabel;
  final String result;
  final Uri sourceUrl;
  final String sourceLabel;
}

class ActivitySnapshot {
  const ActivitySnapshot({
    required this.repository,
    required this.defaultBranch,
    required this.events,
    required this.fetchedAt,
    required this.seatFailureLogFound,
  });

  final String repository;
  final String defaultBranch;
  final List<ActivityEvent> events;
  final DateTime fetchedAt;
  final bool seatFailureLogFound;
}
