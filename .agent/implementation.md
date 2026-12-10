# implementation.md — feature inventory

Statuses: **Verified complete** · **Implemented, not yet verified** · **Partially implemented** · **Not started** · **Blocked** · **Deferred by product decision**.

| Area | Status | Evidence / limits |
|---|---|---|
| App identity and shell (T-00/T-01) | Implemented, not yet verified | CI build path exists; full navigation/device behavior has not been separately confirmed. |
| Secure GitHub token storage (T-02) | Verified complete | Existing saved token survived APK update and connected successfully on owner's Android device. |
| GitHub GraphQL and REST client (T-02) | Verified complete | Live connection test succeeded on device; auth/rate-limit/network mapping covered in CI. |
| GitHub settings screen (T-02) | Verified complete | Owner reached settings and successfully tested GitHub connection on device. |
| Android release INTERNET permission (T-09) | Verified complete | PR #4; Script, Ops and Build APK green; owner confirmed live connection. |
| APK release build pipeline | Verified complete (CI) | T-04 and T-05 APK builds and artifact uploads passed; T-05 signing certificate matches the fixed key. |
| Task cards and ledger (T-03) | Implemented, CI verified | PR #5 head `2c033f5fdd840d6204898ff360dfe2ab60b8181f` passed Build APK/Ops/Script; owner manually downloaded the APK. |
| Seats and handoff (T-04) | Implemented, CI verified | PR #8 merged as `3158bb6b06181820eb684d3a41c2e6f53fb1ccbe`; URL helper regression tests, analyzer, tests, Ops, Script and APK build/upload passed. Device verification remains outstanding. |
| CI and APK browser (T-05) | Implemented, CI verified | PR #9 code commit `d2cde88f786806f46c38f424582f2b38a225aa7d`: Ops/Script/Build APK all green; real Actions runs/jobs/artifacts, secure redirect-aware ZIP download, verified cache write, Android share sheet, 30-second refresh throttle, explicit cache/error states and bilingual UI. Owner-device behavior remains unverified. |
| Inbox and notifications (T-06) | Implemented, not yet verified | Real inbox screen wired into the shell; items built from the task cards, the ops ledger, the Actions runs and the real pull request states; local notifications 17.2.4 with a silent baseline and durable event deduplication; local analyzer clean and 183 tests green; the CI gates of the pull request and the owner-device behaviour are still outstanding. |
| Repositories and activity (T-07) | Merged; device confirmation pending | Repository/default branch/branches/latest commits/open PRs from one GraphQL query; explicit pagination and fresh PR-state detail; activity from generated ledger + optional seat-failure log; bilingual screens wired into navigation. PR #15 merged; 197 tests and Release APK green on its final PR head. |
| First release and post-ledger build ordering (T-08) | In progress | Release candidate 1.0.1+2; Arabic release notes; Ops `release-apk` job waits for successful `ledger` publication and uploads `android-apk-post-ledger`. Pending PR CI, merged-run proof of job ordering, final artifact and owner device report. |

## Verification log
- 2026-12-10 — T-07 PR #15 merged as `4e254c9c65aed1fde6342831809aad9d62e7588e`; task-card reconciliation PR #16 merged as `426112528f1b4cfab1e177db5c6be1b6e7195d05`; Ops `48577318000` regenerated the ledger and exposed T-08 as READY.
- 2026-12-10 — T-07 branch `agent/T-07`, corrected PR #15 head `d5d369ea97b78fd7671d5f26eb138e44bd95d8f2`: Ops, Script, Agent audit, Analyze, 197 tests, Release APK and upload all green (runs `48565088580`, `48565088136`, `48565089082`). Device installation not verified.
- 2026-12-10 — T-06 on `agent/seatA/T-06`: local Flutter 3.47.9 analyzer without warnings or errors, 183 tests green, `tool/ci_android_selftest.sh` 39/39, and the Android injection checked against a real `flutter create` scaffold. The CI gates of the pull request are recorded on the task card.
- 2026-12-09 — T-02 CI run `48312716121`: analyzer, tests, APK build/upload, Ops, Script and agent memory audit green.
- 2026-12-09 — T-09 PR #4: Script check, Ops and Build APK green; owner device-confirmed GitHub connection.
- 2026-12-09 — T-03 PR #5 head `2c033f5fdd840d6204898ff360dfe2ab60b8181f`: Build APK, Ops and Script all SUCCESS; owner manually downloaded the APK.
- 2026-12-09 — T-04 PR #8 head `e79305856f5e960ea5d13004b346b755ccbb9543`: Ops `48385643415`, Script `48385643049`, Build APK `48385643570` all SUCCESS; merged as `3158bb6b06181820eb684d3a41c2e6f53fb1ccbe`.
- 2026-12-09 — T-05 code commit `d2cde88f786806f46c38f424582f2b38a225aa7d`: Ops `48387178081`, Script `48387177001`, Build APK `48387178167` all SUCCESS; APK artifact `16324804981` uploaded.
