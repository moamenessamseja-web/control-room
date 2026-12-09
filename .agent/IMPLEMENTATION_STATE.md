## Active task: T-03
- Ledger READY listed T-03 after T-02; claimed by seatA on `agent/seatA/T-03`.
- Added pure-Dart front-matter parser, TaskCard model, and ops-ledger section parser.
- Added GitHub-backed task repository: reads task Markdown from the selected repository's default branch and `.ops/LEDGER.md` from `ops-ledger`; caches public card text/statuses in SharedPreferences, never credentials.
- Added task list grouped into READY / IN PROGRESS / WAITING / BLOCKED / DONE / NEEDS REVIEW / UNKNOWN, with details for lane, frozen paths, acceptance body, resume hint, PR, CI, evidence and update date.
- Explicit card state takes precedence over potentially stale generated ledger state. Todo may use explicit ledger status; dependency-only status is visibly marked inferred; absent state/evidence stays Unknown or Needs Review.
- Expanded T-03 lane to include `lib/ui/shell.dart`, `lib/ui/strings.dart`, `test/shell_test.dart`, and `test/strings_test.dart` so the screen is reachable and bilingual.
- Tests added for real Control Room card shapes, ledger parsing, state precedence, GitHub task fetch, offline cache fallback, drawer navigation and bilingual strings.
- Flutter-App-Template has no task-card samples on main; do not invent template task fixtures.
- Status: implementation committed to the branch; awaiting PR CI and review. Not yet CI-verified.
