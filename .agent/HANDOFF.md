# HANDOFF.md — 60-second start

1. Read `AGENTS.md`, gateway `.agent/README.md`, Engineering in Charge skill, then `IMPLEMENTATION_STATE.md`.
2. T-02 is merged into main by PR #3; merge commit: `e2694657665e2391c8e83d7940e4bbd6ca057048`.
3. Owner installed APKs from commits `601abda` and `e269465`; both show the same GitHub connection failure despite internet access.
4. Active fix: PR for T-09, branch `agent/seatA/T-09-android-internet-permission`. It injects INTERNET into the generated release manifest and adds a self-test.
5. Do not start T-03 until T-09 CI is green and owner confirms the new APK connects to GitHub.
6. APK package remains `com.moamen.control_room`; do not change applicationId or touch `pubspec.lock`.
7. Token must remain only in secure storage; never print it, log it, or send it anywhere except `api.github.com`.
