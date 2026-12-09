# IMPLEMENTATION_STATE.md — checkpoint 2026-12-09

## Baseline
- Main after PR #4 squash merge: `a1c26e29fb2c92b12a12e435f4716f48539235cd`.
- PR #4 head built: `cbda05e7a61227fa0c91925bf3e1e952825e02d8`.
- T-02 merge: `e2694657665e2391c8e83d7940e4bbd6ca057048`.
- Current work branch: `agent/seatA/T-03`.

## Verified T-09 root cause and resolution
- The repository does not commit `android/`; CI generates it using Flutter 3.47.9 and then runs `tool/ci_android.sh`.
- Flutter 3.47.9's generated main manifest does not declare `android.permission.INTERNET`; the previous injection script added notification entries only.
- PR #4 injects INTERNET idempotently into the generated main manifest and adds regression checks for presence, XML validity and no duplication.
- CI for PR #4: Script check #18 (48324980820), Ops #22 (48324981819), Build APK #23 (48324982428) all SUCCESS on PR head `cbda05e7a61227fa0c91925bf3e1e952825e02d8`.
- Owner installed that APK over the prior installation and confirmed GitHub connection succeeded using the previously saved token. This is device-confirmed.
- PR #4 merged to main as squash commit `a1c26e29fb2c92b12a12e435f4716f48539235cd`.

## T-02
- Secure token storage, GitHub client, settings UI and tests merged in PR #3.
- The earlier APKs from `601abda` and `e269465` failed because the generated release manifest lacked INTERNET, not because the saved token was invalid.
- The same previously saved token now connects successfully in the T-09 APK.

## Active task: T-03
- Ledger READY listed T-03 after T-02; task claimed by seatA on `agent/seatA/T-03`.
- Scope: pure-Dart front-matter parser and TaskCard; read task files and ops-ledger; task list/detail UI; explicit vs inferred state; offline cached list.
- Source inspection: Control Room has real task-card front matter in `.ops/tasks/T-01.md`, T-02, T-03 and T-09. Flutter-App-Template has no task-card files on main after template cleanup; its `.ops/PLAN.md` and `.ops/README.md` document the template's own coordination conventions. Do not invent template task examples.
- Next: inspect exact source shapes and current app navigation/data APIs; implement parser with explicit supported YAML subset, then add fixtures from real Control Room cards and the template's available ops docs. Respect T-03 lane and frozen `pubspec.lock`.

## Outstanding
- No T-03 code has been implemented or CI-verified yet.
- Keep GitHub reads read-only. Do not add dispatch/merge/write API capability.
- Do not touch `pubspec.lock` or modify remote repository content from the app.
