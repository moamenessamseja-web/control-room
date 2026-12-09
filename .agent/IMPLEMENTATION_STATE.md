# IMPLEMENTATION_STATE.md — checkpoint 2026-12-09

## Current baseline
- Main now includes the T-04 corrective PR #8, squash-merged as `3158bb6b06181820eb684d3a41c2e6f53fb1ccbe`.
- PR #8 head `e79305856f5e960ea5d13004b346b755ccbb9543`: Ops `48385643415`, Script check `48385643049`, Build APK `48385643570` all SUCCESS. Analyze, tests and APK build/upload passed. This is CI verification, not owner-device verification.
- T-04 original integration PR #7 merge `fc851ac8cd99df57237b17263cb63b20e38545dd` had failed Analyze because the task-card URL escaped the default-branch interpolation and left an unused variable.
- T-04 correction now uses `taskCardUri`, removes the unused local, and has pure-Dart URL tests. The shell navigation test was also corrected to assert page content rather than a duplicate ancestor match.
- Owner manually downloaded the APK from T-03 commit `2c033f5fdd840d6204898ff360dfe2ab60b8181f`; this does not verify T-04 or T-05 on device.
- Active T-05 PR #9: branch `agent/seatC/T-05`; code head before this documentation checkpoint: `e5cbcc90a889d4f5e4655f8f8275580241d11191`.
- CI on that T-05 head: Build APK run `48386442998` IN_PROGRESS; Ops run `48386443911` PENDING; Script check run `48386442719` PENDING. Re-check exact head SHA before trusting any result.

## T-02 and T-09
- Secure token storage, GitHub client, settings UI and tests merged in PR #3.
- GitHub client pins authenticated requests to `api.github.com`, uses read-only REST/GraphQL and distinguishes auth, permission, rate-limit and network failures.
- PR #4 injects Android INTERNET permission into the generated release manifest. Script/Ops/APK CI passed; owner confirmed GitHub connectivity on device using the already-saved token.
- Token remains in `flutter_secure_storage` only. Never log or expose it.

## T-03 — merged
- PR #5 merged. Head `2c033f5fdd840d6204898ff360dfe2ab60b8181f`: Build APK, Ops and Script check all SUCCESS. Owner manually downloaded that APK.
- Added task-card/front-matter parser, ops-ledger parser, GitHub task reads, SharedPreferences cache/offline fallback, grouped task list/detail UI, Arabic/English strings and navigation.

## T-04 — merged and CI verified
- PR #7 introduced seats and evidence-only handoff but its integration build failed.
- PR #8 corrected the default-branch URL interpolation with a pure helper, removed the unused local, and added URL regression tests.
- PR #8 also corrected the brittle shell test that counted the same seat tile twice through an ancestor finder.
- PR #8 merged as `3158bb6b06181820eb684d3a41c2e6f53fb1ccbe`; Ops, Script check, Analyze, tests, APK build and artifact upload all passed on PR head `e79305856f5e960ea5d13004b346b755ccbb9543`.
- T-04 is CI-verified; it is not yet owner-device-verified.

## T-05 — CI & Build Center
- Real GitHub Actions runs are read from the repository selected in `AppSettings.repository`. Jobs and artifacts are read only when a run is opened; artifacts are scoped to that run.
- Reuses the existing `GitHubClient` and secure token store. No second token store, hardcoded repository, or GitHub write operations.
- Status and conclusion remain separate facts. Malformed entries are skipped rather than invented.
- Artifact download validates the exact GitHub archive endpoint, explicitly disables automatic HTTP redirects, validates the redirect destination, and never forwards Authorization to the storage host.
- Download validates ZIP signature and the GitHub-reported byte size, writes into the exact Android app cache path obtained through the generated native bridge, then verifies the saved file length before reporting success.
- A real Android FileProvider/share-sheet action exposes the saved ZIP to the user. The generated Android scaffold is patched by `tool/ci_android.sh`; its idempotence and channel/provider wiring are checked by `tool/ci_android_selftest.sh`.
- Missing-token errors are distinct from network errors. Only an actual network failure can fall back to cached runs; malformed API responses and 401/403/404/rate-limit answers remain visible errors.
- A newly created screen/controller hydrates its in-memory state from the recent cache inside the 30-second refresh window. Manual refresh always requests the network. No background polling.
- Arabic RTL and English LTR states are wired into the real CI & Builds destination.
- T-05 implementation is on `agent/seatC/T-05`, PR #9. CI for the current code head is still running/pending as listed above. No APK or device verification is claimed for T-05.

## Fixed constraints
- Flutter 3.47.9; applicationId `com.moamen.control_room`.
- `pubspec.lock` is frozen and untouched.
- Preserve ChangeNotifier + InheritedNotifier, existing GitHubClient/token store, Arabic/English strings and RTL/LTR.
- No backend, FCM, AI website automation, background polling, or GitHub write operations in this wave.
- Never claim CI green, artifact download, or device verification without direct evidence.
