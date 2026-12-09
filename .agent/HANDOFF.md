# HANDOFF.md — 60-second start

1. Read gateway `.agent/README.md`, Engineering in Charge skill, Flutter CI skill, then target `AGENTS.md` and `.agent/README.md`.
2. Current main baseline: T-04 integration PR #7 merged as `fc851ac8cd99df57237b17263cb63b20e38545dd`.
3. **Main is not currently Build-APK green:** Ops run `48371546877` passed; Build APK run `48371546410` failed in Analyze.
4. Root cause: `lib/features/seats/seats_page.dart:44` declares `_defaultBranch`, but its intended use in the task-card URL is escaped as `\$_defaultBranch`. PR #8 is open on `agent/seatD/T-04` with a pure-Dart URL helper and regression test. Latest head `e5ec84acde83a6d064bf9c058e3c866f985b701c`; CI runs are not yet visible. Do not mix this repair into T-05.
5. T-03 PR #5 is merged; its head `2c033f5fdd840d6204898ff360dfe2ab60b8181f` passed Build APK/Ops/Script. Owner manually downloaded that APK; it is not the T-04 build.
6. T-09 INTERNET permission fix is device-confirmed for GitHub connectivity using the previously saved token.
7. T-05 branch: `agent/seatC/T-05`. Task/plan setup commits: `0d32f3e` and `7d1eaca`. The branch was created from main after T-04 merge and contains task definition only; implementation has not started.
8. T-05 lane: `lib/features/ci/**`, `lib/data/actions/**`, `lib/ui/shell.dart`, `lib/ui/strings.dart`, `pubspec.yaml`, `test/ci/**`, `test/ci_*.dart`, `test/shell_test.dart`, `test/strings_test.dart`. Never touch `pubspec.lock`.
9. T-05 must read actual Actions runs/jobs/artifacts, safely follow artifact redirects without forwarding Authorization to external storage, provide a real local-download result or honest manual fallback, and throttle automatic refresh to <1 list refresh / 30 seconds.
10. Keep GitHub access read-only. No workflow dispatch, rerun, cancel, merge, or repository writes. Never expose the token.
