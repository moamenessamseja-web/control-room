import 'package:control_room/domain/inbox/inbox_builder.dart';
import 'package:control_room/domain/inbox/inbox_item.dart';
import 'package:control_room/domain/inbox/inbox_source.dart';
import 'package:control_room/domain/ops/front_matter_parser.dart';
import 'package:control_room/domain/ops/task_card.dart';
import 'package:flutter_test/flutter_test.dart';

const _parser = FrontMatterParser();
const _builder = InboxBuilder();

TaskCard _card({
  String id = 'T-06',
  String state = 'todo',
  String seat = '',
  String pr = '',
  String ci = '',
  String updated = '2026-12-10',
  bool withDependsOn = true,
}) {
  final dependsOn = withDependsOn ? 'depends_on: [T-03]' : '';
  final text = '''
---
id: $id
title: The inbox card
phase: v1-inbox
$dependsOn
seat: "$seat"
lane:
  - lib/features/inbox
frozen: []
state: $state
pr: "$pr"
head_sha: ""
ci: "$ci"
evidence: ""
resume_hint: ""
updated: $updated
---

## Acceptance
- The inbox works.
''';
  return _parser.parseTaskCard(text);
}

InboxFacts _facts({
  List<TaskCard> cards = const <TaskCard>[],
  Map<String, TaskStatus> ledger = const <String, TaskStatus>{},
  List<InboxCiRun> runs = const <InboxCiRun>[],
  Map<int, InboxPullRequest> pullRequests = const <int, InboxPullRequest>{},
  Set<String> doneTaskIds = const <String>{},
}) {
  return InboxFacts(
    repository: 'owner/repo',
    defaultBranch: 'main',
    cards: cards,
    ledger: ledger,
    doneTaskIds: doneTaskIds,
    runs: runs,
    pullRequests: pullRequests,
  );
}

InboxCiRun _run({
  int id = 42,
  String conclusion = 'failure',
  String status = 'completed',
}) {
  return InboxCiRun(
    id: id,
    name: 'Build APK',
    status: status,
    conclusion: conclusion,
    branch: 'agent/seatA/T-06',
    title: 'feat(T-06): the inbox',
    runNumber: 7,
    url: Uri.parse('https://github.com/owner/repo/actions/runs/$id'),
    updatedAt: DateTime.utc(2026, 12, 10, 9),
  );
}

InboxPullRequest _pullRequest({
  int number = 12,
  String state = 'OPEN',
  bool merged = false,
  bool isDraft = false,
}) {
  return InboxPullRequest(
    number: number,
    state: state,
    merged: merged,
    isDraft: isDraft,
    title: 'feat(T-06): the inbox',
    author: 'seatA',
    baseBranch: 'main',
    headBranch: 'agent/seatA/T-06',
    url: Uri.parse('https://github.com/owner/repo/pull/$number'),
    updatedAt: DateTime.utc(2026, 12, 10, 10),
  );
}

void main() {
  group('failed workflow runs', () {
    test('a failed run becomes a critical confirmed item with a stable identity', () {
      final items = _builder.build(_facts(runs: <InboxCiRun>[_run()]));
      expect(items, hasLength(1));
      expect(items.first.type, InboxItemType.ciFailure);
      expect(items.first.priority, InboxPriority.critical);
      expect(items.first.confidence, InboxConfidence.confirmed);
      expect(items.first.id, 'ci:42');
      expect(items.first.link.toString(),
          'https://github.com/owner/repo/actions/runs/42');
      expect(items.first.facts[InboxFact.branch], 'agent/seatA/T-06');
    });

    test('a successful run is not an item', () {
      final items = _builder.build(
        _facts(runs: <InboxCiRun>[_run(conclusion: 'success')]),
      );
      expect(items, isEmpty);
    });

    test('a run that is still moving is not a failure', () {
      final items = _builder.build(
        _facts(runs: <InboxCiRun>[_run(status: 'in_progress', conclusion: 'unknown')]),
      );
      expect(items, isEmpty);
    });
  });

  group('pull requests that wait for the owner', () {
    test('an open pull request of a finished card is an owner decision', () {
      final items = _builder.build(_facts(
        cards: <TaskCard>[_card(state: 'done', pr: '12', ci: 'green')],
        pullRequests: <int, InboxPullRequest>{12: _pullRequest()},
      ));
      expect(items, hasLength(1));
      expect(items.first.type, InboxItemType.ownerDecision);
      expect(items.first.priority, InboxPriority.high);
      expect(items.first.confidence, InboxConfidence.confirmed);
      expect(items.first.id, 'pr:owner/repo#12');
      expect(items.first.facts[InboxFact.pullRequest], '#12');
      expect(items.first.taskId, 'T-06');
    });

    test('an open pull request of a card that is still running is not an item', () {
      final items = _builder.build(_facts(
        cards: <TaskCard>[_card(state: 'in_progress', pr: '12')],
        pullRequests: <int, InboxPullRequest>{12: _pullRequest()},
      ));
      expect(items, isEmpty);
    });

    test('a merged pull request is not something the owner still has to do', () {
      final items = _builder.build(_facts(
        cards: <TaskCard>[_card(state: 'done', pr: '12', ci: 'green')],
        pullRequests: <int, InboxPullRequest>{
          12: _pullRequest(state: 'CLOSED', merged: true),
        },
      ));
      expect(items, isEmpty);
    });

    test('a draft pull request is not waiting for a merge decision', () {
      final items = _builder.build(_facts(
        cards: <TaskCard>[_card(state: 'done', pr: '12', ci: 'green')],
        pullRequests: <int, InboxPullRequest>{12: _pullRequest(isDraft: true)},
      ));
      expect(items, isEmpty);
    });

    test('a pull request that was closed without merging is an owner decision', () {
      final items = _builder.build(_facts(
        cards: <TaskCard>[_card(state: 'done', pr: '12', ci: 'green')],
        pullRequests: <int, InboxPullRequest>{
          12: _pullRequest(state: 'CLOSED'),
        },
      ));
      expect(items, hasLength(1));
      expect(items.first.id, 'pr:owner/repo#12:closed');
    });

    test('a pull request that was never read stays unknown', () {
      final items = _builder.build(_facts(
        cards: <TaskCard>[_card(state: 'done', pr: '12', ci: 'green')],
      ));
      expect(items, isEmpty);
    });
  });

  group('cards that wait', () {
    test('a ready card without a seat is an item with a link to the card', () {
      final items = _builder.build(_facts(
        cards: <TaskCard>[_card(state: 'todo', seat: '')],
        doneTaskIds: <String>{'T-03'},
      ));
      expect(items, hasLength(1));
      expect(items.first.type, InboxItemType.unassignedCard);
      expect(items.first.priority, InboxPriority.normal);
      expect(items.first.confidence, InboxConfidence.inferred);
      expect(items.first.id, 'card:T-06@2026-12-10:ready');
      expect(items.first.link.toString(),
          'https://github.com/owner/repo/blob/main/.ops/tasks/T-06.md');
    });

    test('a ready card that has a seat is not an item', () {
      final items = _builder.build(_facts(
        cards: <TaskCard>[_card(state: 'todo', seat: 'seatA')],
        doneTaskIds: <String>{'T-03'},
      ));
      expect(items, isEmpty);
    });

    test('a card whose dependency is not done is not ready', () {
      final items = _builder.build(_facts(cards: <TaskCard>[_card(state: 'todo')]));
      expect(items, isEmpty);
    });

    test('a blocked card waits for the owner', () {
      final items = _builder.build(_facts(cards: <TaskCard>[_card(state: 'blocked')]));
      expect(items, hasLength(1));
      expect(items.first.type, InboxItemType.ownerDecision);
      expect(items.first.confidence, InboxConfidence.confirmed);
      expect(items.first.id, 'card:T-06@2026-12-10:blocked');
    });

    test('a card without dependencies asks for a review', () {
      final items =
          _builder.build(_facts(cards: <TaskCard>[_card(state: 'todo', withDependsOn: false)]));
      expect(items, hasLength(1));
      expect(items.first.type, InboxItemType.ownerDecision);
      expect(items.first.id, 'card:T-06@2026-12-10:review');
    });
  });

  test('the order is the CI failure, then the owner, then the card without a seat', () {
    final items = _builder.build(_facts(
      cards: <TaskCard>[
        _card(id: 'T-05', state: 'done', pr: '12', ci: 'green'),
        _card(id: 'T-06', state: 'todo', seat: ''),
      ],
      doneTaskIds: <String>{'T-03', 'T-05'},
      runs: <InboxCiRun>[_run()],
      pullRequests: <int, InboxPullRequest>{12: _pullRequest()},
    ));
    expect(items.map((item) => item.type).toList(), <InboxItemType>[
      InboxItemType.ciFailure,
      InboxItemType.ownerDecision,
      InboxItemType.unassignedCard,
    ]);
  });

  test('the same facts always give the same items with the same identities', () {
    final facts = _facts(
      cards: <TaskCard>[_card(state: 'todo', seat: '')],
      doneTaskIds: <String>{'T-03'},
      runs: <InboxCiRun>[_run()],
    );
    final first = _builder.build(facts);
    final second = _builder.build(facts);
    expect(first.map((item) => item.id).toList(),
        second.map((item) => item.id).toList());
  });
}
