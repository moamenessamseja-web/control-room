# HANDOFF.md — 60-second start

1. Read `AGENTS.md`, gateway `.agent/README.md`, Engineering in Charge skill, then `IMPLEMENTATION_STATE.md`.
2. T-02 code is CI-verified on `601abda01d53931888a8db58977a71cba7300199`; PR #3 is open: https://github.com/moamenessamseja-web/control-room/pull/3
3. Successful run: https://github.com/moamenessamseja-web/control-room/actions/runs/48312716121 — analyze, 28 tests, APK build/upload, Ops, Script check and memory audit all passed.
4. APK artifact: Actions run → Artifacts → `android-apk`; package `com.moamen.control_room`; APK SHA-256 `6ee7c30feff8ae5939fd66c50058e61d6de4301768b31143de68e2124c770d8e`.
5. No physical-device confirmation yet. Owner should install and test token save, GitHub connection, account display and token deletion before merge.
6. Do not touch `pubspec.lock`, do not merge as agent, and do not start T-03 until PR #3 is merged and the generated ledger marks it READY.
7. Token must remain only in secure storage; never print it, log it, or send it anywhere except `api.github.com`.
