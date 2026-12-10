# HANDOFF.md — 60-second start

1. Read gateway `.agent/README.md`, Engineering in Charge skill, Flutter CI skill, then `AGENTS.md` and this repository's `.agent/README.md`.
2. Main includes T-07 PR #15 (`4e254c9c65aed1fde6342831809aad9d62e7588e`) and T-07 card reconciliation PR #16 (`426112528f1b4cfab1e177db5c6be1b6e7195d05`).
3. Verified `ops-ledger` after PR #16: T-07 DONE; T-08 READY. Ops run `48577318000` successfully regenerated/published the ledger.
4. T-08 is active on `agent/T-08`, with no seat assigned per owner instruction. It bumps `pubspec.yaml` to `1.0.1+2`, adds `docs/RELEASE.md`, and adds a post-ledger release build job to `.github/workflows/ops.yml`.
5. Important build ordering: PR Build APK is early validation only. The normal Build APK push run can race Ops. The canonical install artifact must be `android-apk-post-ledger`, produced by Ops job `release-apk` only after `needs: [ledger]` succeeds. This new job is not yet verified until a T-08 merge triggers it.
6. Do not edit `.ops/LEDGER.md` manually. It is generated and published by the Ops reusable workflow.
7. T-07 functionality is merged: repositories/branches/latest commits/open PRs, fresh PR state details, activity from ledger and optional failure log, and confirmed READY kickoff handoff.
8. Preserve Flutter 3.47.9, applicationId `com.moamen.control_room`, fixed CI signing key, frozen `pubspec.lock`, generated Android scaffold policy, Arabic/English and RTL/LTR.
9. App-side GitHub stays read-only; no backend, FCM, or AI website automation. Never expose tokens.
10. Do not claim device verification. After T-08 merges, wait for Ops ledger success and the `android-apk-post-ledger` artifact; owner will test the merged APK and provide UX feedback.
