# .agent/ — start here

Project: **GrapAI Control Room** · Owner: moamenessamseja-web · Stack: Flutter / Android · Bootstrapped: 2026-12-09

This folder is the project's durable engineering memory. Read in order; update it as implementation evidence changes.

| # | File | Purpose |
|---|---|---|
| 1 | `BRIEF.md` | Owner direction and engineering interpretation |
| 2 | `ENGINEERING_RULES.md` | Execution rules, architecture constraints and verification |
| 3 | `IMPLEMENTATION_STATE.md` | Current checkpoint, baseline, evidence and next steps |
| 4 | `HANDOFF.md` | Fast continuation pointer |
| 5 | `implementation.md` | Honest feature inventory |
| 6 | `ARCHITECTURE.md` | Current architecture and data flows |
| 7 | `CHANGELOG.md` | Implemented changes and verification results |
| 8 | `LESSONS.md` | Evidence-based failures and corrections |
| 9 | `DECISIONS.md` | Owner-approved decisions and frozen scope |
| 10 | `HTTP_ONLY.md` | Byte-identical gateway instructions for API-only execution |

## Start protocol
1. Read the gateway `.agent/README.md`, then the Engineering in Charge skill and `.agent/RUN.md`.
2. Read this project's `AGENTS.md`, `.ops/LEDGER.md` on `ops-ledger`, task card and the state files above.
3. Verify branch head and latest CI before relying on a written status.
4. Work only on a task branch and within its card lane. Never merge; the owner does that after device confirmation.

## Stop protocol
Update state, handoff, inventory and changelog after a green build. Never claim CI, artifact or device verification without evidence. Keep secrets out of every repository file and log.
