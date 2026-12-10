/// Pure-Dart handoff text generation. It never assigns a seat or contacts an AI provider.
import '../ops/task_card.dart';

class HandoffDraft {
  const HandoffDraft({
    required this.text,
    required this.warnings,
    this.isKickoff = false,
  });

  final String text;
  final List<String> warnings;
  final bool isKickoff;

  bool get canCopy => text.isNotEmpty && warnings.isEmpty;
}

class HandoffComposer {
  const HandoffComposer();

  HandoffDraft compose({
    required TaskCard task,
    required String nextSeat,
    TaskStatus? resolvedStatus,
    bool statusIsInferred = false,
  }) {
    final warnings = <String>[];
    final resumeHint = task.resumeHint.trim();
    final selectedSeat = nextSeat.trim();
    final acceptance = _acceptanceSection(task.body);
    final status = resolvedStatus ?? _cardStatus(task);
    final isKickoff = status == TaskStatus.ready;

    if (selectedSeat.isEmpty) {
      warnings.add('لم يُحدَّد المقعد التالي.');
    }
    if (status != TaskStatus.ready && status != TaskStatus.inProgress) {
      warnings.add('لا يمكن إنشاء تسليم قبل أن تكون المهمة READY أو IN PROGRESS.');
    }
    if (statusIsInferred) {
      warnings.add('حالة المهمة مستنتجة وليست مؤكدة في الدفتر؛ لا يمكن إنشاء تسليم قبل تأكيد READY.');
    }
    if (!isKickoff && resumeHint.isEmpty) {
      warnings.add('البطاقة لا تحتوي على resume_hint؛ لا يمكن إنشاء استئناف مكتمل.');
    }
    if (acceptance.isEmpty) {
      warnings.add('لم يُعثر على قسم القبول في البطاقة؛ لن تُخترع معايير بديلة.');
    }

    if (warnings.isNotEmpty) {
      return HandoffDraft(
        text: '',
        warnings: List.unmodifiable(warnings),
        isKickoff: isKickoff,
      );
    }

    final text = <String>[
      'المهمة ${task.id}: ${task.title}',
      isKickoff ? 'نوع التسليم: بدء جديد (READY)' : 'نوع التسليم: استكمال (IN PROGRESS)',
      'المقعد التالي المختار: $selectedSeat',
      '',
      if (isKickoff) ...[
        'المسارات المسموح بها كما وردت في البطاقة:',
        task.lane.join(', '),
        '',
        'وصف المهمة ونطاقها كما وردا في البطاقة:',
        task.body.trim(),
      ] else ...[
        'نقطة الاستئناف (من البطاقة كما هي):',
        resumeHint,
      ],
      '',
      'معايير القبول (مقتبسة من البطاقة كما هي):',
      acceptance,
    ].join('\n');

    return HandoffDraft(
      text: text,
      warnings: const <String>[],
      isKickoff: isKickoff,
    );
  }

  TaskStatus _cardStatus(TaskCard task) {
    switch (task.state) {
      case TaskCardState.todo:
        return TaskStatus.needsReview;
      case TaskCardState.inProgress:
        return TaskStatus.inProgress;
      case TaskCardState.waiting:
        return TaskStatus.waiting;
      case TaskCardState.blocked:
        return TaskStatus.blocked;
      case TaskCardState.done:
        return TaskStatus.done;
      case TaskCardState.unknown:
        return TaskStatus.unknown;
    }
  }

  String _acceptanceSection(String markdown) {
    final lines = markdown.split('\n');
    var start = -1;
    for (var i = 0; i < lines.length; i++) {
      final heading = lines[i].trim();
      if (RegExp(r'^##\s+').hasMatch(heading) &&
          (heading.contains('القبول') ||
              heading.toLowerCase().contains('acceptance'))) {
        start = i + 1;
        break;
      }
    }
    if (start < 0) return '';

    var end = lines.length;
    for (var i = start; i < lines.length; i++) {
      if (RegExp(r'^##\s+').hasMatch(lines[i].trim())) {
        end = i;
        break;
      }
    }
    return lines.sublist(start, end).join('\n').trim();
  }
}
