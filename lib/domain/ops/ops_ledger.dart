import 'task_card.dart';

/// Parses task statuses from the generated Markdown ledger.
class OpsLedger {
  const OpsLedger();

  Map<String, TaskStatus> parse(String markdown) {
    final statuses = <String, TaskStatus>{};
    TaskStatus? currentSection;
    for (final rawLine in markdown.split('\n')) {
      final line = rawLine.trim();
      if (line.startsWith('## ')) {
        currentSection = _sectionStatus(line.substring(3));
        continue;
      }
      if (currentSection == null || !line.startsWith('|')) continue;
      final cells = line
          .split('|')
          .map((cell) => cell.trim())
          .where((cell) => cell.isNotEmpty)
          .toList(growable: false);
      if (cells.isEmpty || !RegExp(r'^T-\d+$').hasMatch(cells.first)) continue;
      statuses[cells.first] = currentSection;
    }
    return Map.unmodifiable(statuses);
  }

  TaskStatus? _sectionStatus(String heading) {
    final normalized = heading.trim().toUpperCase();
    if (normalized.startsWith('READY')) return TaskStatus.ready;
    if (normalized.startsWith('IN PROGRESS')) return TaskStatus.inProgress;
    if (normalized.startsWith('WAITING')) return TaskStatus.waiting;
    if (normalized.startsWith('BLOCKED')) return TaskStatus.blocked;
    if (normalized.startsWith('DONE')) return TaskStatus.done;
    return null;
  }
}
