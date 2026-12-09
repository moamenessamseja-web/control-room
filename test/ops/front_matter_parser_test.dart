import 'package:control_room/domain/ops/front_matter_parser.dart';
import 'package:control_room/domain/ops/task_card.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const parser = FrontMatterParser();

  test('parses the real Control Room T-01 card shape with block lists', () {
    const source = '''
---
id: T-01
title: الهيكل — الدرج الجانبي، الثيم، RTL، الإعدادات والتخزين
phase: v1-foundation
depends_on: [T-00]
seat: ""
lane:
  - lib/app.dart
  - lib/main.dart
frozen: []
state: done
pr: "2"
head_sha: "88a372b"
ci: green
evidence: "Build APK 48296262909, Ops 48296262210"
resume_hint: "منجزة؛ التالي T-02"
updated: 2026-12-09
---

# الهيكل
''';
    final card = parser.parseTaskCard(source);
    expect(card.id, 'T-01');
    expect(card.title, contains('الهيكل'));
    expect(card.dependsOn, ['T-00']);
    expect(card.lane, ['lib/app.dart', 'lib/main.dart']);
    expect(card.frozen, isEmpty);
    expect(card.state, TaskCardState.done);
    expect(card.pr, '2');
    expect(card.headSha, '88a372b');
    expect(card.body, contains('# الهيكل'));
    expect(card.resolveStatus().status, TaskStatus.done);
    expect(card.resolveStatus().isInferred, isFalse);
  });

  test('parses empty quoted fields and quoted colons without splitting values', () {
    const source = '''
---
id: T-09
title: إصلاح صلاحية الإنترنت
phase: v1-platform-fix
seat: ""
lane:
  - tool/ci_android.sh
frozen: []
state: done
pr: "4"
ci: "Script check: success"
evidence: "owner: device-confirmed"
resume_hint: ""
updated: 2026-12-09
---
''';
    final card = parser.parseTaskCard(source);
    expect(card.seat, '');
    expect(card.ci, 'Script check: success');
    expect(card.evidence, 'owner: device-confirmed');
    expect(card.resumeHint, '');
  });

  test('uses ledger status for todo and labels dependency-derived status as inferred', () {
    const source = '''
---
id: T-03
title: المهام والدفتر
depends_on: [T-02]
state: todo
---
''';
    final card = parser.parseTaskCard(source);
    final fromLedger = card.resolveStatus(ledgerStatus: TaskStatus.ready);
    expect(fromLedger.status, TaskStatus.ready);
    expect(fromLedger.isInferred, isFalse);
    expect(fromLedger.source, 'ledger');

    final inferred = card.resolveStatus(doneTaskIds: {'T-02'});
    expect(inferred.status, TaskStatus.ready);
    expect(inferred.isInferred, isTrue);
    expect(inferred.source, 'dependencies');
  });

  test('explicit card state takes precedence over a stale ledger row', () {
    const source = '---\nid: T-09\ntitle: Completed\nstate: done\n---';
    final card = parser.parseTaskCard(source);
    final result = card.resolveStatus(ledgerStatus: TaskStatus.inProgress);
    expect(result.status, TaskStatus.done);
    expect(result.source, 'card');
    expect(result.isInferred, isFalse);
  });

  test('missing or unrecognized state is never guessed', () {
    const missing = '---\nid: T-20\ntitle: Missing state\n---';
    const invalid = '---\nid: T-21\ntitle: Invalid state\nstate: started\n---';
    expect(parser.parseTaskCard(missing).resolveStatus().status, TaskStatus.unknown);
    expect(parser.parseTaskCard(invalid).resolveStatus().status, TaskStatus.unknown);
  });

  test('todo without dependency evidence requires review', () {
    const source = '---\nid: T-22\ntitle: No dependency field\nstate: todo\n---';
    final result = parser.parseTaskCard(source).resolveStatus();
    expect(result.status, TaskStatus.needsReview);
    expect(result.isInferred, isFalse);
  });

  test('rejects missing delimiters, duplicate keys and missing identity', () {
    expect(() => parser.parseTaskCard('id: T-01'), throwsFormatException);
    expect(
      () => parser.parseTaskCard('---\nid: T-01\nid: T-02\ntitle: Duplicate\n---'),
      throwsFormatException,
    );
    expect(
      () => parser.parseTaskCard('---\nid: T-01\nstate: todo\n---'),
      throwsFormatException,
    );
  });
}
