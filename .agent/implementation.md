# implementation.md — feature inventory

Statuses: **Verified complete** · **Implemented, not yet verified** · **Partially implemented** · **Not started** · **Blocked** · **Deferred by product decision**.

| Area | Status | Evidence / limits |
|---|---|---|
| App identity and shell (T-00/T-01) | Implemented, not yet verified | CI build path exists; complete navigation/device behavior has not been separately confirmed. |
| Secure GitHub token storage (T-02) | Verified complete | Existing saved token survived APK update and connected successfully on owner's Android device. |
| GitHub GraphQL and REST client (T-02) | Verified complete | Live connection test succeeded on device; auth/rate-limit/network mapping covered in CI. |
| GitHub settings screen (T-02) | Verified complete | Owner reached settings and successfully tested GitHub connection on device. |
| Android release INTERNET permission (T-09) | Verified complete | PR #4; Script, Ops and Build APK green; owner confirmed live connection. |
| APK release build pipeline | Verified complete (CI) | T-04 PR #8 head built and uploaded APK successfully; no claim of device installation for that build. |
| Task cards and ledger (T-03) | Implemented, CI verified | PR #5 head `2c033f5fdd840d6204898ff360dfe2ab60b8181f` passed Build APK/Ops/Script; owner manually downloaded the APK. |
| Seats and handoff (T-04) | Implemented, CI verified | PR #8 merged as `3158bb6b06181820eb684d3a41c2e6f53fb1ccbe`; URL helper regression tests, analyzer, tests, Ops, Script and APK build/upload passed. Device verification remains outstanding. |
| CI and APK browser (T-05) | Implemented, not yet verified | PR #9 implements real Actions runs/jobs/artifacts, secure redirect-aware ZIP download, verified cache write, Android share sheet, 30-second refresh throttle, explicit cache/error states and bilingual UI. Latest code head `e5cbcc90a889d4f5e4655f8f8275580241d11191`; Build APK in progress and Ops/Script pending. Device behavior not verified. |
| Inbox and notifications (T-06) | Not started | Depends on T-03 and T-05. |
| Repositories and activity (T-07) | Not started | Depends on T-02 and T-03. |

## Verification log
- 2026-12-09 — T-02 CI run `48312716121`: analyzer, tests, APK build/upload, Ops, Script and agent memory audit green.
- 2026-12-09 — T-09 PR #4: Script check, Ops and Build APK green; owner device-confirmed GitHub connection.
- 2026-12-09 — T-03 PR #5 head `2c033f5fdd840d6204898ff360dfe2ab60b8181f`: Build APK, Ops and Script all SUCCESS; owner manually downloaded the APK.
- 2026-12-09 — T-04 PR #8 head `e79305856f5e960ea5d13004b346b755ccbb9543`: Ops `48385643415`, Script `48385643049`, Build APK `48385643570` all SUCCESS; merged as `3158bb6b06181820eb684d3a41c2e6f53fb1ccbe`.
- 2026-12-09 — T-05 current code head `e5cbcc90a889d4f5e4655f8f8275580241d11191`: Build APK `48386442998` IN_PROGRESS; Ops `48386443911` PENDING; Script `48386442719` PENDING. No result promoted before completion.
