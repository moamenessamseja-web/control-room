# HANDOFF.md — 60-second start

1. Current main baseline before this reconciliation: `4756d129ed728f20a41c931277fa4b8c1c780262`; T-08 PR #17 is merged and its release APK is now owner-device accepted (owner report 2026-12-11).
2. Canonical release artifact: `android-apk-post-ledger`, ID `16422436633`, from Ops run `48580081129`; version `1.0.1+2`, applicationId `com.moamen.control_room`.
3. Owner device report: app opens and works; `IN PROGRESS` is visible; pull-to-refresh updates Tasks; all main sections are present; switching to other repositories loads and works.
4. T-08 is marked DONE in the current reconciliation branch/PR; do not revert it to IN PROGRESS. This acceptance covers the reported flows only, not every notification, CI or artifact edge case.
5. Preserve Flutter `3.47.9`, applicationId `com.moamen.control_room`, fixed CI signing key, frozen `pubspec.lock`, generated Android scaffold policy, Arabic/English and RTL/LTR.
6. App-side GitHub remains read-only. No backend, FCM, AI website automation or GitHub write operations. Never expose tokens.
7. Next project direction: (a) audit anonymous seat lifecycle/probe/cooldown/failover in `Flutter-Android-Build`; (b) harden `Flutter-App-Template` clone startup so HTTP_ONLY, Engineering in Charge, Flutter CI, Design and OPS are explicit and discoverable; (c) return to Control Room seat UX only after the source-of-truth contract is settled.
8. Seat IDs stay anonymous (`seatA`…`seatL`). The owner keeps the seat-to-model mapping outside repositories. Do not infer or commit provider names, model names, tiers, capabilities or private links.
9. For any code task: read gateway `.agent/README.md`, then Engineering in Charge first; activate Flutter CI, Design and Agent Orchestration as applicable. If no shell/git, use the full `.agent/HTTP_ONLY.md` API path.
10. Do not edit generated `.ops/LEDGER.md`; refresh it through the Ops workflow after merge. Never push to `main`.
