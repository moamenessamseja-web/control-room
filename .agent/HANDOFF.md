# HANDOFF.md — 60-second start

1. Read gateway `.agent/README.md`, Engineering in Charge skill, Flutter CI skill, then target `AGENTS.md` and `.agent/README.md`.
2. Main baseline: `a1c26e29fb2c92b12a12e435f4716f48539235cd` (PR #4 squash merge).
3. T-09 is merged and device-confirmed for GitHub connectivity: PR #4 fixed INTERNET in the generated manifest; owner used the already-saved token successfully.
4. T-03 branch `agent/seatA/T-03`, PR #5, head `2c033f5fdd840d6204898ff360dfe2ab60b8181f`: Build APK, Ops and Script check all SUCCESS (runs 48334839613 / 48334839784 / 48334838965). Owner manually downloaded this APK successfully. PR #5 is still open and must NOT be merged by an agent.
5. Active T-04 branch: `agent/seatB/T-04`, stacked directly on T-03 head `2c033f5fdd840d6204898ff360dfe2ab60b8181f`. Do not rebase it onto main while PR #5 remains open.
6. T-04 adds local seat mapping, evidence-only handoff composition, copy/open/manual fallback, task-card opening and local acknowledgement. It reuses `KeyValueStorage`; `url_launcher: 6.3.2` is the only new dependency.
7. T-04 lane includes `lib/features/seats`, `lib/domain/handoff`, `test/handoff`, `lib/ui/shell.dart`, `lib/ui/strings.dart`, `test/shell_test.dart`, `test/strings_test.dart`, and `pubspec.yaml`. Never touch `pubspec.lock`.
8. T-04 PR #6 is open and ready for review against `agent/seatA/T-03` (head `ecb4109ae71d269ab56b6fd90c88de7516473fae`). No CI runs/statuses are visible yet for this head. Inspect the PR checks after GitHub starts them; do not merge.
9. GitHub app access remains read-only; no remote mutation, dispatch or merge methods. Never expose the token.
