/// Pure-Dart handoff text generation. It never assigns a seat or contacts an AI provider.
import '../ops/task_card.dart';

class HandoffDraft {
  const HandoffDraft({
    required this.text,
    required this.warnings,
  });

  final String text;
  final List<String> warnings;

  bool get canCopy => text.isNotEmpty && warnings.isEmpty;
}

class HandoffComposer {
  const HandoffComposer();

  HandoffDraft compose({
    required TaskCard task,
    required String nextSeat,
  }) {
    final warnings = <String>[];
    final resumeHint = task.resumeHint;
    final selectedSeat = nextSeat.trim();
    final acceptance = _acceptanceSection(task.body);

    if (selectedSeat.isEmpty) {
      warnings.add('لم يُحدَّد المقعد التالي.');
    }
    if (resumeHint.trim().isEmpty) {
      warnings.add('البطاقة لا تحتوي على resume_hint؛ لا يمكن إنشاء تسليم مكتمل.');
    }
    if (acceptance.isEmpty) {
      warnings.add('لم يُعثر على قسم القبول في البطاقة؛ لن تُخترع معايير بديلة.');
    }

    if (warnings.isNotEmpty) {
      return HandoffDraft(text: '', warnings: List.unmodifiable(warnings));
    }

    final text = <String>[
      'استكمال المهمة ${task.id}: ${task.title}',
      'المقعد التالي المختار: $selectedSeat',
      '',
      'نقطة الاستئناف (من البطاقة كما هي):',
      resumeHint,
      '',
      'معايير القبول (مقتبسة من البطاقة كما هي):',
      acceptance,
      '',
      'أعد بناء الحالة من البطاقة والفرع الحالي. لا تعِد تنفيذ الأجزاء المنجزة.',
    ].join('\n');

    return HandoffDraft(text: text, warnings: const <String>[]);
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
