# HANDOFF.md — 60-second start

1. Read gateway `.agent/README.md`, Engineering in Charge skill, Flutter CI skill, then `AGENTS.md` and this repository's `.agent/README.md`.
2. T-07 PR #15 merged as `4e254c9c65aed1fde6342831809aad9d62e7588e`; T-07 reconciliation PR #16 merged as `426112528f1b4cfab1e177db5c6be1b6e7195d05`.
3. T-08 PR #17 merged into main as `16af8bc23175da1c1d7b9a978581a9b6c243dfb7`; PR head `c657bb4a0837518abfde17b6bbbcd1802ee3ad4f`. Version is `1.0.1+2`.
4. Verified post-merge sequence: Ops run `48580081129` published the ledger successfully; only afterward did `Release APK (after ledger)` job `149271216587` start and pass Analyze, 197 tests, APK build and upload.
5. Canonical install artifact: `android-apk-post-ledger`, ID `16422436633`; APK SHA-256 `3e16b80b63dc0a88bece093f5035a27f270355c2acdd82113a431541995f8042`; signer SHA-256 `136966601854d1bd1397841d7d5ef10f1145bd8ac71c49f8ac6812857f136233`. Do not use PR artifact `android-apk` or standard main-push artifact.
6. T-08 card remains IN PROGRESS pending owner device/UX validation. Branch `chore/reconcile-T08-release-evidence` records PR #17, CI, artifact ID and SHA in the task card and memory docs. No seat is assigned.
7. After installation, open Tasks and pull down (or tap sync) to force-refresh task cards and the live `ops-ledger`; do not rely on an older cached snapshot.
8. T-07 features are merged: repositories/branches/latest commits/open PRs, fresh PR state details, activity from ledger and optional failure log, and confirmed READY kickoff handoff.
9. Preserve Flutter 3.47.9, applicationId `com.moamen.control_room`, fixed CI signing key, frozen `pubspec.lock`, generated Android scaffold policy, Arabic/English and RTL/LTR.
10. App-side GitHub remains read-only. No backend, FCM, or AI website automation. Never expose tokens. Do not claim device verification before the owner's report.
