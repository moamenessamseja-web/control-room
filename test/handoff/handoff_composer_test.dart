import 'package:control_room/domain/handoff/handoff_composer.dart';
import 'package:control_room/domain/ops/task_card.dart';
import 'package:flutter_test/flutter_test.dart';

TaskCard card({
  String resumeHint = 'ابدأ من commit 123، ولا تكرر الاختبارات الناجحة.',
  String body = '## الهدف\nشرح المهمة.\n\n## القبول (قابل للتحقق)\n1. اختبار أول حرفيًا.\n2. اختبار ثانٍ حرفيًا.\n\n## ملاحظات\nلا شيء.',
  String rawState = 'in_progress',
}) {
  return TaskCard(
    id: 'T-04',
    title: 'المقاعد والـhandoff',
    phase: 'v1-seats',
    dependsOn: const <String>['T-03'],
    seat: 'seatA',
    lane: const <String>['lib/features/seats'],
    frozen: const <String>[],
    rawState: rawState,
    pr: '',
    headSha: '',
    ci: '',
    evidence: '',
    resumeHint: resumeHint,
    updated: '2026-12-09',
    body: body,
    fields: const <String, Object?>{},
  );
}

void main() {
  const composer = HandoffComposer();

  test('copies the task id, selected next seat, resume hint and acceptance verbatim', () {
    final task = card();
    final draft = composer.compose(task: task, nextSeat: 'seatB');

    expect(draft.canCopy, isTrue);
    expect(draft.text, contains('T-04'));
    expect(draft.text, contains('المقعد التالي المختار: seatB'));
    expect(draft.text, contains(task.resumeHint));
    expect(draft.text, contains('1. اختبار أول حرفيًا.\n2. اختبار ثانٍ حرفيًا.'));
  });

  test('a READY card creates a kickoff without requiring resume_hint', () {
    final task = card(rawState: 'todo', resumeHint: '');
    final draft = composer.compose(
      task: task,
      nextSeat: 'seatB',
      resolvedStatus: TaskStatus.ready,
    );

    expect(draft.canCopy, isTrue);
    expect(draft.isKickoff, isTrue);
    expect(draft.text, contains('بدء جديد (READY)'));
    expect(draft.text, contains(task.body));
    expect(draft.text, contains('lib/features/seats'));
    expect(draft.text, contains('1. اختبار أول حرفيًا.\n2. اختبار ثانٍ حرفيًا.'));
  });

  test('a todo card without a confirmed READY status is not treated as a kickoff', () {
    final draft = composer.compose(
      task: card(rawState: 'todo', resumeHint: ''),
      nextSeat: 'seatB',
    );

    expect(draft.canCopy, isFalse);
    expect(draft.warnings.join(' '), contains('READY'));
  });

  test('an inferred READY status is not enough to create a kickoff', () {
    final draft = composer.compose(
      task: card(rawState: 'todo', resumeHint: ''),
      nextSeat: 'seatB',
      resolvedStatus: TaskStatus.ready,
      statusIsInferred: true,
    );

    expect(draft.canCopy, isFalse);
    expect(draft.warnings.join(' '), contains('مستنتجة'));
  });

  test('an IN PROGRESS card still requires its resume_hint', () {
    final draft = composer.compose(task: card(resumeHint: ''), nextSeat: 'seatB');

    expect(draft.canCopy, isFalse);
    expect(draft.text, isEmpty);
    expect(draft.warnings.join(' '), contains('resume_hint'));
  });

  test('a waiting card cannot be handed off as a kickoff', () {
    final draft = composer.compose(
      task: card(rawState: 'todo', resumeHint: ''),
      nextSeat: 'seatB',
      resolvedStatus: TaskStatus.waiting,
    );

    expect(draft.canCopy, isFalse);
    expect(draft.warnings.join(' '), contains('READY'));
  });

  test('does not invent acceptance criteria when the section is missing', () {
    final draft = composer.compose(
      task: card(body: '## الهدف\nوصف فقط.\n\n## النطاق\nلا يوجد قبول.'),
      nextSeat: 'seatB',
    );

    expect(draft.canCopy, isFalse);
    expect(draft.text, isEmpty);
    expect(draft.warnings.join(' '), contains('قسم القبول'));
  });

  test('requires an explicitly selected next seat', () {
    final draft = composer.compose(task: card(), nextSeat: '');

    expect(draft.canCopy, isFalse);
    expect(draft.warnings.join(' '), contains('المقعد التالي'));
  });
}
