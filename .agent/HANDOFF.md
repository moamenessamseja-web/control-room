# HANDOFF.md — 60-second start

1. Read `AGENTS.md`, gateway `.agent/README.md`, gateway Engineering in Charge skill, then `IMPLEMENTATION_STATE.md`.
2. Current task: T-02 on `agent/seatA/T-02`; PR #3: https://github.com/moamenessamseja-web/control-room/pull/3
3. Base: `6875b38aa6f21b97a8c88dc12ecbdcb1e0e7fb06`.
4. First CI: analyzer, Ops gate, Script check and agent-memory audit passed; two widget tests failed because their test host omitted Scaffold. Fixed in the latest test commit; rerun CI before trusting the result.
5. Do not merge, do not touch `pubspec.lock`, and do not start T-03 before T-02 is merged and READY appears in `ops-ledger`.
6. Token must remain only in secure storage. Never print it, log it, or send it anywhere except `api.github.com`.
