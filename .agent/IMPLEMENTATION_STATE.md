# IMPLEMENTATION_STATE.md — checkpoint 2026-12-09

## Baselines and branches
- Main includes T-02 merge commit: `e2694657665e2391c8e83d7940e4bbd6ca057048` (PR #3 merged).
- T-02 implementation commit: `601abda01d53931888a8db58977a71cba7300199`; CI run 48312716121 passed.
- Owner installed APKs from both `601abda` and `e269465`; both produced the same GitHub connection failure while the phone had internet access.
- Active branch: `agent/seatA/T-09-android-internet-permission`.

## T-09 diagnosis and implementation
- Confirmed platform fact: this repository does not commit `android/`; CI generates it with `flutter create`, then runs `tool/ci_android.sh`.
- Inspected the Flutter Android app template at the pinned workflow family: its generated main manifest contains no INTERNET permission. The existing injection script added notification permissions only.
- Implemented: `tool/ci_android.sh` now idempotently injects `android.permission.INTERNET` into the generated main manifest and fails loudly if it is absent.
- Implemented: `tool/ci_android_selftest.sh` checks the permission, validates the generated XML, and checks that a second script run does not duplicate the permission.
- Added task T-09 and registered it in `.ops/PLAN.md`.
- Diagnosis status: confirmed missing permission in the unmodified Flutter template + missing injection in project script; this is the leading root cause of the release APK failure. Still requires CI and live-device confirmation.

## Earlier T-02 evidence
- Analyzer and 28 tests passed; APK built/uploaded; Ops and Script check passed on code commit `601abda`.
- APK package: `com.moamen.control_room`; previous APK SHA-256: `6ee7c30feff8ae5939fd66c50058e61d6de4301768b31143de68e2124c770d8e`.
- T-02 still has NOT been verified against a real fine-grained PAT on the owner's phone.

## Open items / next
1. Finish T-09 CI; inspect the exact run SHA and Build APK result.
2. Owner installs the T-09 APK and tests the existing saved token; do not ask for a new token unless a 401 is shown.
3. If connection succeeds, mark T-09 device-confirmed and proceed to T-03. If not, collect a safe diagnostic that exposes only exception category/status and never token/header/body secrets.
4. Do not start T-03 until T-09 is green and the owner confirms live GitHub connection.
