# IMPLEMENTATION_STATE.md — checkpoint 2026-12-09

## Baseline
- Main after PR #4 squash merge: `a1c26e29fb2c92b12a12e435f4716f48539235cd`.
- PR #4 head built: `cbda05e7a61227fa0c91925bf3e1e952825e02d8`.
- T-02 merge: `e2694657665e2391c8e83d7940e4bbd6ca057048`.
- Current work branch: `agent/seatB/T-04`, stacked on `agent/seatA/T-03` at `2c033f5fdd840d6204898ff360dfe2ab60b8181f`.
- Current review: PR #5 (T-03) remains open and unmerged; T-04 implementation branch is being prepared as a stacked PR.

## Verified T-09 root cause and resolution
- The repository does not commit `android/`; CI generates it using Flutter 3.47.9 and then runs `tool/ci_android.sh`.
- Flutter 3.47.9's generated main manifest did not declare `android.permission.INTERNET`; the previous injection script added notification entries only.
- PR #4 injects INTERNET idempotently into the generated main manifest and adds regression checks for presence, XML validity and no duplication.
- CI for PR #4: Script check #18 (48324980820), Ops #22 (48324981819), Build APK #23 (48324982428) all SUCCESS on PR head `cbda05e7a61227fa0c91925bf3e1e952825e02d8`.
- Owner installed that APK over the prior installation and confirmed GitHub connection succeeded using the previously saved token. This is device-confirmed.
- PR #4 merged to main as squash commit `a1c26e29fb2c92b12a12e435f4716f48539235cd`.

## T-02
- Secure token storage, GitHub client, settings UI and tests merged in PR #3.
- The earlier APKs from `601abda` and `e269465` failed because the generated release manifest lacked INTERNET, not because the saved token was invalid.
- The same previously saved token now connects successfully in the T-09 APK.

## Active task: T-03
- Ledger READY listed T-03 after T-02; claimed by seatA on `agent/seatA/T-03`.
- Added pure-Dart front-matter parser, TaskCard model, and ops-ledger section parser.
- Added GitHub-backed task repository: reads task Markdown from the selected repository's default branch and `.ops/LEDGER.md` from `ops-ledger`; caches public card text/statuses in SharedPreferences, never credentials.
- Added task list grouped into READY / IN PROGRESS / WAITING / BLOCKED / DONE / NEEDS REVIEW / UNKNOWN, with details for lane, frozen paths, acceptance text, resume hint, PR, CI, evidence and update date.
- Explicit card state takes precedence over potentially stale generated ledger state. Todo may use explicit ledger status; dependency-only classification is visibly marked inferred; absent state/evidence stays Unknown or Needs Review.
- Expanded T-03 lane to include `lib/ui/shell.dart`, `lib/ui/strings.dart`, `test/shell_test.dart`, and `test/strings_test.dart` so the screen is reachable and bilingual.
- Tests added for real Control Room card shapes, ledger parsing, state precedence, GitHub task fetch, offline cache fallback, drawer navigation and bilingual strings.
- Flutter-App-Template has no task-card samples on main; do not invent template fixtures.
- PR #5 head `2c033f5fdd840d6204898ff360dfe2ab60b8181f`: Build APK run `48334839613`, Ops run `48334839784`, and Script check run `48334838965` all SUCCESS. Owner manually downloaded the APK from this commit successfully. PR #5 remains open and unmerged; no claim is made here about device behavior beyond the owner's confirmation.

## Active task: T-04
- Branch: `agent/seatB/T-04`, based exactly on the successful T-03 APK commit `2c033f5fdd840d6204898ff360dfe2ab60b8181f`; PR #5 is intentionally not merged.
- Expanded the T-04 lane for the seats screen, shared shell/localization integration, tests and `pubspec.yaml`; `pubspec.lock` remains untouched and frozen.
- Implemented local anonymous-seat mappings and local acknowledgements by reusing the existing `KeyValueStorage` / `PrefsStorage` abstraction.
- Implemented evidence-only handoff composition from `TaskCard`: task id, manually selected next seat, original `resume_hint`, and the acceptance section copied from the card. Missing required evidence disables copy and displays warnings.
- Added an injectable launch coordinator; the UI only reports success when the platform launcher returns true. Missing/failed links copy the ready prompt for manual continuation. Task-card opening uses the repository's actual default branch.
- Added domain and persistence/launch tests. PR #6 is open as a stacked PR against `agent/seatA/T-03`; the GitHub Actions API currently returns no runs/statuses for its head `ecb4109ae71d269ab56b6fd90c88de7516473fae`. T-04 has not yet been compiled or tested by CI.

## Outstanding
- PR #5 / T-03 is still open; T-04 is stacked on it and must not be retargeted to main until T-03 is merged by the owner.
- T-04 requires CI analyzer, tests, Ops lane gate, Script check, and APK build. Owner-device verification remains outstanding.
- PR #5 remains intentionally unmerged. Do not retarget PR #6 to `main` or merge either PR without the owner.
- T-03 has not yet been device-verified beyond the owner's successful manual APK download.
- Keep the app's GitHub access read-only; do not add dispatch/merge/write API capability.
- Do not touch `pubspec.lock` or change applicationId. Never print or log the GitHub token.
