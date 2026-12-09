# implementation.md — feature inventory

Statuses: **Verified complete** · **Implemented, not yet verified** · **Partially implemented** · **Not started** · **Blocked** · **Deferred by product decision**.

| Area | Status | Evidence / limits |
|---|---|---|
| App identity and shell (T-00/T-01) | Implemented, not yet verified | CI green; full shell/device navigation not separately confirmed. |
| Secure GitHub token storage (T-02) | Verified complete | Existing saved token survived APK update and connected successfully on owner's Android device. |
| GitHub GraphQL and REST client (T-02) | Verified complete | Live connection test succeeded on device; 28 tests passed in CI. |
| GitHub settings screen (T-02) | Verified complete | Owner reached settings and successfully tested GitHub connection on device. |
| Android release INTERNET permission (T-09) | Verified complete | PR #4; Script check #18, Ops #22, Build APK #23 green; owner confirmed live connection. |
| APK release build | Verified complete (CI) | PR #4 APK built and installed over prior app; signer continuity allowed update. |
| Task cards and ledger (T-03) | Implemented, not yet verified | PR #5 adds parser, ops-ledger reader, GitHub task fetch, cached fallback, task list/details, Arabic/English navigation and tests; CI pending. |
| Seats and handoff (T-04) | Not started | Depends on T-03. |
| CI and APK browser (T-05) | Not started | Depends on T-02. |
| Inbox and notifications (T-06) | Not started | Depends on T-03 and T-05. |
| Repositories and activity (T-07) | Not started | Depends on T-02 and T-03. |

## Verification log
- 2026-12-09 — T-02 CI run 48312716121: analyzer green, 28/28 tests green, APK build/upload green, Ops and Script check green, agent memory audit green.
- 2026-12-09 — T-09 PR #4 head `cbda05e7a61227fa0c91925bf3e1e952825e02d8`: Script check #18, Ops #22, Build APK #23 all green; owner device-confirmed GitHub connection.
- 2026-12-09 — PR #4 squash-merged to main as `a1c26e29fb2c92b12a12e435f4716f48539235cd`.
- 2026-12-09 — PR #5 T-03 implementation submitted; Script check passed, Ops and Build APK workflows running on head `f9e5a02892c06d6b5f46ac896265890bb0039f86`.
