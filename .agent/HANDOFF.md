# HANDOFF.md — 60-second start

1. Read gateway `.agent/README.md`, Engineering in Charge skill, Flutter CI skill, then target `AGENTS.md` and `.agent/README.md`.
2. Main baseline: `a1c26e29fb2c92b12a12e435f4716f48539235cd` (PR #4 squash merge).
3. T-09 is DONE: generated release Manifest now includes INTERNET; CI #18/#22/#23 green; owner installed the PR #4 APK and confirmed GitHub connection using the existing saved token.
4. T-02 is device-confirmed through that successful live connection; earlier APKs from `601abda` / `e269465` are superseded.
5. Active task: T-03 on `agent/seatA/T-03`. Read its card and stay inside its lane: `lib/features/tasks`, `lib/domain/ops`, `test/ops`.
6. Template caveat: Flutter-App-Template currently has no task-card samples on main; it retains its own `.ops/PLAN.md` and `.ops/README.md`. Use actual Control Room cards for front-matter fixtures; do not fabricate template cards.
7. Do not modify `pubspec.lock`, change applicationId, or add GitHub write/mutation methods.
8. Token remains in secure storage; never print or log it.
