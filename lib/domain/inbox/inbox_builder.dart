/// Builds the inbox out of the facts that were read from GitHub.
///
/// The rules are the product rules of the card:
///   * a confirmed CI failure comes first;
///   * a delivery or a review that waits for the owner comes next;
///   * a ready card without a seat comes last.
///
/// A pull request that is merely open is not an item: its actual state is read first, and an
/// open pull request only counts when the card says the work behind it is finished.
library;

import '../handoff/task_card_uri.dart';
import '../ops/task_card.dart';
import 'inbox_item.dart';
import 'inbox_source.dart';

/// Everything the inbox is built from.
class InboxFacts {
  const InboxFacts({
    required this.repository,
    required this.defaultBranch,
    required this.cards,
    required this.ledger,
    required this.doneTaskIds,
    required this.runs,
    required this.pullRequests,
  });

  final String repository;

  /// The branch the repository reads from, used to build the link of a task card.
  final String defaultBranch;

  final List<TaskCard> cards;

  /// The statuses of the generated ledger.
  final Map<String, TaskStatus> ledger;

  /// The ids of the tasks that are really done, so a dependency can be trusted.
  final Set<String> doneTaskIds;

  final List<InboxCiRun> runs;

  /// The pull requests that were really read, by their number.
  final Map<int, InboxPullRequest> pullRequests;
}

/// Builds the items of the inbox. Pure: the same facts always give the same items in the same
/// order.
class InboxBuilder {
  const InboxBuilder();

  List<InboxItem> build(InboxFacts facts) {
    final items = <InboxItem>[
      ..._ciFailures(facts),
      ..._ownerDecisions(facts),
      ..._unassignedCards(facts),
    ];
    items.sort(_compare);
    return List.unmodifiable(items);
  }

  /// A finished run with a failure conclusion. The conclusion is what GitHub says, so the item
  /// is a fact and not a guess.
  List<InboxItem> _ciFailures(InboxFacts facts) {
    final items = <InboxItem>[];
    for (final run in facts.runs) {
      if (!run.failed) continue;
      items.add(InboxItem(
        id: 'ci:' + run.id.toString(),
        type: InboxItemType.ciFailure,
        title: run.title.trim().isNotEmpty ? run.title.trim() : run.name,
        source: run.name,
        sourcePath: '/repos/' + facts.repository + '/actions/runs/' + run.id.toString(),
        priority: InboxPriority.critical,
        confidence: InboxConfidence.confirmed,
        link: run.url,
        occurredAt: run.updatedAt,
        facts: <InboxFact, String>{
          if (run.branch.trim().isNotEmpty) InboxFact.branch: run.branch,
          if (run.runNumber != null) InboxFact.runNumber: '#' + run.runNumber.toString(),
          if (run.conclusion.trim().isNotEmpty) InboxFact.status: run.conclusion,
          if (run.name.trim().isNotEmpty) InboxFact.workflow: run.name,
        },
      ));
    }
    return items;
  }

  /// The deliveries and the reviews that wait for the owner.
  List<InboxItem> _ownerDecisions(InboxFacts facts) {
    final items = <InboxItem>[];
    final usedPullRequests = <int>{};
    for (final card in facts.cards) {
      final resolution = card.resolveStatus(
        ledgerStatus: facts.ledger[card.id],
        doneTaskIds: facts.doneTaskIds,
      );
      final number = _pullRequestNumber(card.pr);
      final pullRequest = number == null ? null : facts.pullRequests[number];

      // A pull request that is still open and whose work is finished waits for the owner.
      // A pull request that was closed without merging never delivered: the owner has to look.
      if (pullRequest != null &&
          !pullRequest.isDraft &&
          _cardIsFinished(card) &&
          (pullRequest.isOpen || pullRequest.isClosedWithoutMerge) &&
          usedPullRequests.add(pullRequest.number)) {
        items.add(InboxItem(
          id: pullRequest.isOpen
              ? 'pr:' + facts.repository + '#' + pullRequest.number.toString()
              : 'pr:' + facts.repository + '#' + pullRequest.number.toString() + ':closed',
          type: InboxItemType.ownerDecision,
          title: card.title,
          source: 'PR #' + pullRequest.number.toString(),
          sourcePath: '/repos/' + facts.repository + '/pulls/' + pullRequest.number.toString(),
          priority: InboxPriority.high,
          confidence: InboxConfidence.confirmed,
          link: pullRequest.url ?? _cardLink(facts, card),
          occurredAt: pullRequest.updatedAt,
          taskId: card.id,
          facts: <InboxFact, String>{
            InboxFact.pullRequest: '#' + pullRequest.number.toString(),
            if (pullRequest.author.trim().isNotEmpty) InboxFact.author: pullRequest.author,
            if (pullRequest.baseBranch.trim().isNotEmpty)
              InboxFact.baseBranch: pullRequest.baseBranch,
            if (pullRequest.headBranch.trim().isNotEmpty)
              InboxFact.headBranch: pullRequest.headBranch,
            InboxFact.cardState: resolution.status.wireValue,
            if (card.seat.trim().isNotEmpty) InboxFact.seat: card.seat,
          },
        ));
        continue;
      }

      // A blocked card cannot move on its own: only the owner can unblock it.
      if (card.state == TaskCardState.blocked) {
        items.add(InboxItem(
          id: 'card:' + card.id + '@' + card.updated + ':blocked',
          type: InboxItemType.ownerDecision,
          title: card.title,
          source: card.id,
          sourcePath: '.ops/tasks/' + card.id + '.md',
          priority: InboxPriority.high,
          confidence: InboxConfidence.confirmed,
          link: _cardLink(facts, card),
          taskId: card.id,
          facts: <InboxFact, String>{
            InboxFact.cardState: resolution.status.wireValue,
            if (card.seat.trim().isNotEmpty) InboxFact.seat: card.seat,
          },
        ));
        continue;
      }

      // A card that asks for a review has no dependency and no owner yet.
      if (resolution.status == TaskStatus.needsReview) {
        items.add(InboxItem(
          id: 'card:' + card.id + '@' + card.updated + ':review',
          type: InboxItemType.ownerDecision,
          title: card.title,
          source: card.id,
          sourcePath: '.ops/tasks/' + card.id + '.md',
          priority: InboxPriority.high,
          confidence: resolution.isInferred
              ? InboxConfidence.inferred
              : InboxConfidence.confirmed,
          link: _cardLink(facts, card),
          taskId: card.id,
          facts: <InboxFact, String>{
            InboxFact.cardState: resolution.status.wireValue,
            if (card.seat.trim().isNotEmpty) InboxFact.seat: card.seat,
          },
        ));
      }
    }
    return items;
  }

  /// A ready card with no seat: the work is possible and nobody is doing it.
  List<InboxItem> _unassignedCards(InboxFacts facts) {
    final items = <InboxItem>[];
    for (final card in facts.cards) {
      if (card.seat.trim().isNotEmpty) continue;
      final resolution = card.resolveStatus(
        ledgerStatus: facts.ledger[card.id],
        doneTaskIds: facts.doneTaskIds,
      );
      if (resolution.status != TaskStatus.ready) continue;
      items.add(InboxItem(
        id: 'card:' + card.id + '@' + card.updated + ':ready',
        type: InboxItemType.unassignedCard,
        title: card.title,
        source: card.id,
        sourcePath: '.ops/tasks/' + card.id + '.md',
        priority: InboxPriority.normal,
        confidence: resolution.isInferred ? InboxConfidence.inferred : InboxConfidence.confirmed,
        link: _cardLink(facts, card),
        taskId: card.id,
        facts: <InboxFact, String>{
          InboxFact.cardState: resolution.status.wireValue,
        },
      ));
    }
    return items;
  }

  /// True when the card says the work behind the pull request is finished.
  bool _cardIsFinished(TaskCard card) {
    if (card.state == TaskCardState.done) return true;
    final ci = card.ci.toLowerCase();
    return ci.contains('green') || ci.contains('success');
  }

  int? _pullRequestNumber(String raw) {
    final digits = raw.trim();
    if (digits.isEmpty) return null;
    final value = int.tryParse(digits);
    if (value == null || value <= 0) return null;
    return value;
  }

  Uri? _cardLink(InboxFacts facts, TaskCard card) {
    try {
      return taskCardUri(
        repository: facts.repository,
        defaultBranch: facts.defaultBranch,
        taskId: card.id,
      );
    } on ArgumentError {
      return null;
    }
  }

  /// Critical first, then the owner's business, then the rest. Inside one priority the newest
  /// fact comes first, and the identity breaks the tie so the order never flickers.
  int _compare(InboxItem a, InboxItem b) {
    final byPriority = a.priority.index.compareTo(b.priority.index);
    if (byPriority != 0) return byPriority;
    final aTime = a.occurredAt;
    final bTime = b.occurredAt;
    if (aTime != null && bTime != null) {
      final byTime = bTime.compareTo(aTime);
      if (byTime != 0) return byTime;
    } else if (aTime != null) {
      return -1;
    } else if (bTime != null) {
      return 1;
    }
    return a.id.compareTo(b.id);
  }
}
