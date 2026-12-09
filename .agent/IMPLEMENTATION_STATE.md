# IMPLEMENTATION_STATE.md — checkpoint 2026-12-09

## Current baseline
- T-03 PR #5 merged.
- T-04 integration PR #7 merged as `fc851ac8cd99df57237b17263cb63b20e38545dd`.
- T-04 merge CI: Ops passed; Build APK failed at Analyze due the task-card URL's escaped `\$_defaultBranch` interpolation and unused field.
- T-04 corrective PR #8: `agent/seatD/T-04`. Fixes task-card URL using the actual repository default branch via a pure helper, removes the obsolete `ownerAndName` local, and adds regression tests. Awaiting CI; no device verification claimed.
- T-05 PR #9 is open on `agent/seatC/T-05`; its CI build inherits the T-04 failure from main. T-05 implementation is separate and should be synchronized after PR #8 merges.
- Owner manually downloaded the APK from T-03 commit `2c033f5fdd840d6204898ff360dfe2ab60b8181f`; this is not a T-04/T-05 device verification.

## T-04 correction details
- `lib/domain/handoff/task_card_uri.dart` builds the canonical GitHub task-card URL and validates repository, default branch, and task ID.
- `SeatsPage` now uses `taskCardUri(repository, defaultBranch, taskId)`; the branch value is interpolated rather than escaped.
- `test/handoff/task_card_uri_test.dart` covers slash-containing branch names and invalid arguments.
- Removed unused `ownerAndName` local.
- CI is the authority; do not claim completion until analyzer, tests, Ops, Script and APK build pass.

## Fixed constraints
- Flutter 3.47.9; applicationId `com.moamen.control_room`.
- `pubspec.lock` frozen.
- Reuse ChangeNotifier + InheritedNotifier, GitHubClient and secure token store.
- No backend, FCM, AI website automation, background polling or GitHub write operations in this wave.
- Never claim CI green, artifact download or device verification without direct evidence.
