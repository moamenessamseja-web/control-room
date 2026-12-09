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
| CI and APK browser (T-05) | Implemented, not yet verified | Implemented on `agent/seatC/T-05`: real Actions runs/jobs/artifacts, redirect-aware artifact download with a verified local write and an honest manual fallback, 30-second refresh throttle, cached data with a banner, Arabic/English states. Local: analyzer clean in the T-05 lane, 121 tests pass, and main + PR #8 + T-05 passes 123 tests. CI on the pull request and device behaviour on the owner's phone are still outstanding. |
| Inbox and notifications (T-06) | Not started | Depends on T-03 and T-05. |
| Repositories and activity (T-07) | Not started | Depends on T-02 and T-03. |

## Verification log
- 2026-12-09 — T-02 CI run 48312716121: analyzer green, 28/28 tests green, APK build/upload green, Ops and Script check green, agent memory audit green.
- 2026-12-09 — T-09 PR #4 head `cbda05e7a61227fa0c91925bf3e1e952825e02d8`: Script check #18, Ops #22, Build APK #23 all green; owner device-confirmed GitHub connection.
- 2026-12-09 — PR #4 squash-merged to main as `a1c26e29fb2c92b12a12e435f4716f48539235cd`.
- 2026-12-09 — PR #5 T-03 head `2c033f5fdd840d6204898ff360dfe2ab60b8181f`: Build APK, Ops and Script check all SUCCESS (`48334839613` / `48334839784` / `48334838965`); owner manually downloaded the APK.
- 2026-12-09 — T-04 PR #7 merge commit `fc851ac8cd99df57237b17263cb63b20e38545dd`: Ops `48371546877` SUCCESS; Build APK `48371546410` FAILURE at Analyze due unused field `_defaultBranch`. The escaped URL interpolation is the direct code defect.
- 2026-12-09 — T-05 local verification with Flutter 3.47.9 (the version CI pins): `flutter analyze --no-fatal-infos` reports no issue in the T-05 lane and `flutter test` passes 121 tests. The only analyzer warning in the repository is the inherited T-04 one in `lib/features/seats/seats_page.dart`.
- 2026-12-09 — T-05 cross-check (local only, not pushed): main + the PR #8 seats correction + T-05 analyzes without warnings and passes 123 tests, so the repository is expected to turn green once PR #8 lands and main is synchronized.
- 2026-12-09 — pre-existing main defect confirmed: the shell test `a drawer destination opens its page and closes the drawer` already fails on `fc851ac` because the seats tile shows its id twice; the assertion was made precise inside the T-05 lane instead of the seats page being touched.
- 2026-12-09 — T-05 PR #9, head `4a68c2817d49e65993c64c92fa3e5a3242b00b49`: Ops gate run `48380989316` SUCCESS, Script check run `48380988129` SUCCESS, Agent memory audit run `48380989397` SUCCESS, Build APK run `48380989397` FAILURE at Analyze on the inherited T-04 warning `lib/features/seats/seats_page.dart:44`. No warning or error was reported from any T-05 file, and the test step did not run because analyze failed first.
