/// Pure-Dart model of one item in the Control Room inbox.
///
/// Every item is derived from a real source: a GitHub Actions run, a pull request or a task
/// card. A missing fact is never turned into a guess, and the same event always keeps the same
/// identity so the owner is told about it exactly once.
library;

/// What the item is about. The type says what the owner is being asked to do.
enum InboxItemType {
  /// A workflow run that finished with a failure conclusion.
  ciFailure,

  /// A delivery or a review that waits for the owner's decision.
  ownerDecision,

  /// A task card that is ready but has no seat to run it.
  unassignedCard,
}

/// How urgent the item is. The order of the values is the order of the inbox.
enum InboxPriority {
  /// A confirmed CI failure.
  critical,

  /// Something that waits for the owner's decision.
  high,

  /// A ready card without a seat.
  normal,
}

/// Where the fact comes from: read directly from GitHub, or derived from the card and the ledger.
enum InboxConfidence {
  /// The fact was read from GitHub as it is.
  confirmed,

  /// The fact was derived from the task card and the ledger.
  inferred,
}

/// The facts of one item that the screen shows next to the title.
enum InboxFact {
  /// The branch the run belongs to.
  branch,

  /// The number of the pull request, with its hash.
  pullRequest,

  /// The number of the workflow run.
  runNumber,

  /// The status or the conclusion of the run.
  status,

  /// The state of the task card.
  cardState,

  /// The seat the card is assigned to.
  seat,

  /// The author of the pull request.
  author,

  /// The branch the pull request merges into.
  baseBranch,

  /// The branch the pull request comes from.
  headBranch,

  /// The name of the workflow that ran.
  workflow,
}

/// One entry of the inbox.
class InboxItem {
  const InboxItem({
    required this.id,
    required this.type,
    required this.title,
    required this.source,
    required this.sourcePath,
    required this.priority,
    required this.confidence,
    this.link,
    this.occurredAt,
    this.taskId,
    this.facts = const <InboxFact, String>{},
  });

  /// The stable identity of the event. It does not change between syncs, restarts or devices,
  /// so the same event is never announced twice.
  final String id;

  final InboxItemType type;

  /// The subject of the item: the task title, or the title of the workflow run.
  final String title;

  /// The source in machine words: the workflow name, the pull request number or the task id.
  final String source;

  /// Where the item was read from: an API path or a path inside the repository.
  final String sourcePath;

  final InboxPriority priority;

  /// Whether the item is a fact from GitHub or a conclusion drawn from the cards.
  final InboxConfidence confidence;

  /// The place the owner can open to act on this item.
  final Uri? link;

  /// When the fact was last true, as GitHub reported it.
  final DateTime? occurredAt;

  /// The task card the item belongs to, when there is one.
  final String? taskId;

  /// The extra facts of the item, ready to be shown as label and value.
  final Map<InboxFact, String> facts;

  /// True when the item was read from GitHub and not derived.
  bool get isConfirmed => confidence == InboxConfidence.confirmed;
}
