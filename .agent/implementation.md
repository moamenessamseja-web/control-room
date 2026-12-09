# implementation.md — feature inventory

Statuses: **Verified complete** · **Implemented, not yet verified** · **Partially implemented** · **Not started** · **Blocked** · **Deferred by product decision**.

| Area | Status | Evidence / limits |
|---|---|---|
| App identity and shell (T-00/T-01) | Implemented, not yet verified | CI green; complete navigation/device behavior has not been separately confirmed. |
| Secure GitHub token storage (T-02) | Verified complete | Existing saved token survived APK update and connected successfully on owner's Android device. |
| GitHub GraphQL and REST client (T-02) | Verified complete | Live connection test succeeded on device; 28 tests passed in CI. |
| GitHub settings screen (T-02) | Verified complete | Owner reached settings and successfully tested GitHub connection on device. |
| Android release INTERNET permission (T-09) | Verified complete | PR #4; Script check #18, Ops #22, Build APK #23 green; owner confirmed live connection. |
| APK release build | Verified complete (CI) | PR #4 APK built and installed over prior app; signer continuity allowed update. |
| Task cards and ledger (T-03) | Implemented, CI verified | PR #5 merged. Head `2c033f5fdd840d6204898ff360dfe2ab60b8181f` passed Build APK/Ops/Script; owner manually downloaded that APK. Device behavior beyond the owner's report is not verified. |
| Seats and handoff (T-04) | Implemented, integration merged; build blocked | PR #7 merged as `fc851ac8cd99df57237b17263cb63b20e38545dd`; Ops passed, Build APK Analyze failed on unused `_defaultBranch`. Escaped interpolation also breaks task-card URL. Follow-up fix and green APK build required; not device-verified. |
| CI and APK browser (T-05) | Not started | Task and lane prepared on `agent/seatC/T-05`; implementation not started. Depends on T-02. |
| Inbox and notifications (T-06) | Not started | Depends on T-03 and T-05. |
| Repositories and activity (T-07) | Not started | Depends on T-02 and T-03. |

## Verification log
- 2026-12-09 — T-02 CI run 48312716121: analyzer green, 28/28 tests green, APK build/upload green, Ops and Script check green, agent memory audit green.
- 2026-12-09 — T-09 PR #4 head `cbda05e7a61227fa0c91925bf3e1e952825e02d8`: Script check #18, Ops #22, Build APK #23 all green; owner device-confirmed GitHub connection.
- 2026-12-09 — PR #4 squash-merged to main as `a1c26e29fb2c92b12a12e435f4716f48539235cd`.
- 2026-12-09 — PR #5 T-03 head `2c033f5fdd840d6204898ff360dfe2ab60b8181f`: Build APK, Ops and Script check all SUCCESS (`48334839613` / `48334839784` / `48334838965`); owner manually downloaded the APK.
- 2026-12-09 — T-04 PR #7 merge commit `fc851ac8cd99df57237b17263cb63b20e38545dd`: Ops `48371546877` SUCCESS; Build APK `48371546410` FAILURE at Analyze due unused field `_defaultBranch`. The escaped URL interpolation is the direct code defect.
