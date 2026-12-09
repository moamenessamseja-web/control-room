# HANDOFF.md — 60-second start

1. Read gateway `.agent/README.md`, Engineering in Charge skill, Flutter CI skill, then target `AGENTS.md` and `.agent/README.md`.
2. Main baseline: `a1c26e29fb2c92b12a12e435f4716f48539235cd` (PR #4 squash merge).
3. T-09 is DONE and device-confirmed: PR #4 fixed INTERNET in the generated manifest; owner installed APK and confirmed GitHub connectivity using the already-saved token.
4. T-02 is device-confirmed through that live connection; old APKs from `601abda` / `e269465` are superseded.
5. Active task T-03 branch: `agent/seatA/T-03`. Scope now includes `lib/domain/ops`, `lib/features/tasks`, `test/ops`, `lib/ui/shell.dart`, `lib/ui/strings.dart`, `test/shell_test.dart`, and `test/strings_test.dart`.
6. T-03 implements GitHub task-card and `ops-ledger` reads, local cached fallback, task list/details and bilingual navigation. Explicit card state beats stale ledger; inferred dependency state is labelled.
7. Verify the PR CI before marking T-03 done. Do not modify `pubspec.lock`, change applicationId, add GitHub write/mutation methods, or expose the token.
8. Flutter-App-Template has no task-card samples on main; use real Control Room cards as fixtures, do not fabricate template cards.
