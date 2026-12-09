import 'package:control_room/domain/ops/ops_ledger.dart';
import 'package:control_room/domain/ops/task_card.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const parser = OpsLedger();

  test('maps task rows by their READY/IN PROGRESS/WAITING/BLOCKED/DONE sections', () {
    const ledger = '''
# LEDGER
## READY - next task to run
| Task | Title | Seat | Lane | Depends on |
|---|---|---|---|---|
| T-03 | المهام | any | lib/features/tasks | T-02 |

## IN PROGRESS - a seat is on it
| T-04 | المقاعد | seatB | lib/features/seats | T-03 |

## WAITING - dependencies not done
| T-05 | CI | any | lib/features/ci | T-02 |

## BLOCKED
| T-06 | الصندوق | seatA | lib/features/inbox | T-03 |

## DONE
| Task | Title | PR | CI | Evidence |
|---|---|---|---|---|
| T-02 | GitHub | 3 | green | passed |
''';
    final result = parser.parse(ledger);
    expect(result, {
      'T-03': TaskStatus.ready,
      'T-04': TaskStatus.inProgress,
      'T-05': TaskStatus.waiting,
      'T-06': TaskStatus.blocked,
      'T-02': TaskStatus.done,
    });
  });

  test('returns an empty map for a template repository with no task cards or ledger rows', () {
    // Flutter-App-Template currently keeps its own .ops/PLAN.md and .ops/README.md,
    // but its main branch has no .ops/tasks/*.md files after template cleanup.
    expect(parser.parse(''), isEmpty);
  });

  test('does not interpret table headings or summary counts as task rows', () {
    const ledger = '''
| ready | in progress | waiting | blocked | done |
| 2 | 0 | 4 | 0 | 3 |
## READY
| Task | Title | Seat |
| T-07 | Activity | any |
''';
    expect(parser.parse(ledger), {'T-07': TaskStatus.ready});
  });
}
