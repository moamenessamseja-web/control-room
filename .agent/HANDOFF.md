# HANDOFF.md — 60-second start

1. Read `AGENTS.md`, gateway `.agent/README.md`, gateway Engineering in Charge skill, then this folder's `IMPLEMENTATION_STATE.md`.
2. Current task: T-02 on `agent/seatA/T-02`.
3. Base: `6875b38aa6f21b97a8c88dc12ecbdcb1e0e7fb06`; current branch has implementation commits; CI not yet run.
4. Do not merge, do not touch `pubspec.lock`, do not start T-03 before T-02 is merged and READY appears in `ops-ledger`.
5. Token must remain only in secure storage. Never print it, log it, or send it anywhere except `api.github.com`.
6. Next action: open the T-02 PR with `Ops-Task: T-02`, then inspect all CI jobs against the PR head SHA.
