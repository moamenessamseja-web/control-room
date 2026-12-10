# HANDOFF.md — 60-second start

1. Read gateway `.agent/README.md`, Engineering in Charge skill, Flutter CI skill, then this repository's `AGENTS.md` and `.agent/README.md`.
2. Current main includes PR #15 (T-07), merged as `4e254c9c65aed1fde6342831809aad9d62e7588e`; its final PR head was `e06605716485ce14b6bfaeaf3e7460bad842831f`.
3. T-07 implementation is merged. Final PR-head CI: Ops `48566547531`, Script `48566546671`, Agent audit, Analyze, 197 tests, Release APK and upload all SUCCESS.
4. Owner manually installed the T-07 APK. Do not assign a seat; owner explicitly deferred seat selection until the app is complete.
5. T-07 card was stale (`in_progress`) after merge. Branch `chore/reconcile-T07-ledger` corrects it to `done` and records the final PR head, CI, merge SHA and manually installed APK evidence.
6. The generated `ops-ledger` must not be edited manually. Ops run `48573138057` ran before the reconciliation branch was merged and therefore still showed T-07 IN PROGRESS / T-08 WAITING. After merging the reconciliation PR, wait for the new Ops run, then re-read `.ops/LEDGER.md` from `ops-ledger`.
7. Do not start or delegate T-08 until the regenerated ledger explicitly lists T-08 as READY. T-08 requires a release version bump (`1.0.0+1` or higher), `docs/RELEASE.md`, successful Build APK artifact, and owner device report; do not claim device installation before the owner's report.
8. T-07 features: repositories/branches/latest commits/open PRs, fresh PR-state details, activity from the generated ledger and optional seat-failure log, and READY kickoff handoff. App-side GitHub remains read-only; no polling or backend.
9. Use `.agent/HTTP_ONLY.md` for agent-side GitHub branch/commit/PR delivery. Never expose tokens. Never merge without explicit owner authorization; owner has explicitly authorized merging PR #15 only.
10. Preserve Flutter 3.47.9, applicationId `com.moamen.control_room`, frozen `pubspec.lock`, generated Android scaffold policy, Arabic/English and RTL/LTR.

