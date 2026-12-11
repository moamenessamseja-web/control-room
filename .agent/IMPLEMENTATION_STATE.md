# IMPLEMENTATION_STATE.md — checkpoint 2026-12-11 (T-08 owner-device accepted; next: seat governance and template onboarding)

## 2026-12-11 — T-08 owner device acceptance
- Owner installed and exercised the canonical post-ledger APK `android-apk-post-ledger` (artifact `16422436633`) from the merged T-08 release.
- Owner confirmed: app opens and works; `IN PROGRESS` is visible; pull-to-refresh updates the task list; all main sections are present; selecting other repositories loads their data and works.
- T-08 is therefore owner-device accepted and its task card is changed to `done` in this reconciliation PR. This is direct owner report, not a claim that every feature edge case was tested.
- Verified on device at the level reported: basic app startup/navigation, task status rendering, manual refresh, and repository switching. Not separately verified: notification permission/delivery/deduplication, all CI failure cases, and every artifact-download path.
- Next architectural work: audit the anonymous seat lifecycle and failover process in the gateway, then harden template onboarding so clones consistently load HTTP_ONLY, Engineering in Charge, Flutter CI, Design and OPS instructions. Seat-to-model identity remains private to the owner and must not be written to GitHub.


## 2026-12-10 — T-08 merged and canonical post-ledger APK built
- PR #17 merged into main as `16af8bc23175da1c1d7b9a978581a9b6c243dfb7`; PR head `c657bb4a0837518abfde17b6bbbcd1802ee3ad4f`.
- Version: `1.0.1+2`; applicationId remains `com.moamen.control_room`; Flutter remains `3.47.9`; `pubspec.lock` unchanged.
- PR-head checks: Ops Gate `48578995904` SUCCESS; Script `48578995138` SUCCESS; Agent Memory Audit SUCCESS; Analyze SUCCESS; 197 tests passed; PR Build APK and upload SUCCESS (artifact `16422026729`, early validation only).
- Post-merge Ops run `48580081129` completed ledger publication SUCCESS. Verified `ops-ledger` lists T-08 IN PROGRESS, with no READY or WAITING tasks.
- Only after the ledger job succeeded, Ops started `Release APK (after ledger)` job `149271216587`. It passed Analyze, all 197 tests, APK build, APK report and artifact upload.
- Canonical artifact: `android-apk-post-ledger`, ID `16422436633`, archive 25,995,009 bytes, archive digest `sha256:eb743231e4123dbaac54d5ac11d394d22df5b3a824abf41b26d910fa9b467fc3`, expires 2026-12-24T15:29:32Z.
- APK: `app-release.apk`, 54 MB; SHA-256 `3e16b80b63dc0a88bece093f5035a27f270355c2acdd82113a431541995f8042`; signer SHA-256 `136966601854d1bd1397841d7d5ef10f1145bd8ac71c49f8ac6812857f136233`.
- T-08 task card remains IN PROGRESS intentionally: installation, app usage and UX acceptance belong to the owner. This reconciliation PR records the PR, CI and post-ledger artifact evidence in the card and agent memory; it does not claim device validation.
- The standard Build APK workflow still runs concurrently on main. It is not the final install artifact. The canonical artifact is the one produced by Ops after the ledger job.
- No seat is assigned. Do not change T-08 to DONE until the owner reports device results.

## 2026-12-10 — correction after PR #13 merge
- Verified baseline: PR #13 is merged into main as `336f74fdfbb4ff34cae2d86b3421e14cbbd6c91b`; its head was `357d9913823fef19efa6b7d854ee75211faba45d`.
- PR #13 CI on that exact head: Ops `48533377048` SUCCESS; Script check `48533376248` SUCCESS; Build APK `48533377168` SUCCESS.
- Post-merge main CI on merge commit `336f74fdfbb4ff34cae2d86b3421e14cbbd6c91b`: Ops `48537040843` SUCCESS; Build APK `48537040761` SUCCESS.
- The owner confirmed downloading the APK. Do not infer notification behavior after reboot or claim that the permission/notification flow was device-tested.
- Root cause of the stale ledger: PR #13 merged the T-06 card with `state: in_progress`. Ops correctly regenerated the ledger from that card, so T-07 remained waiting. This PR corrects the card's state and evidence; the ledger itself remains CI-generated and must not be edited.
- Superseded: PR #14 is merged and the regenerated ledger now shows T-06 DONE and T-07 READY; T-07 has since started on its own branch.
- Main at T-07 branch creation: `b874fb62f48c1475ad15245e976485365927e0ff`; this supersedes the earlier PR #13 checkpoint.

## 2026-12-10 — T-06 Inbox & Notifications: implemented on `agent/seatA/T-06`
- Baseline: main at `99f1c75919fc3213b5d82a3915947610e84e41ec` (PR #12 merged: the sequenced T-06/T-07 contracts). The LEDGER on `ops-ledger` lists T-06 as READY; the seat router proposed `seatA`.
- The inbox is a real screen, not a placeholder: it is wired into `lib/ui/shell.dart` and opens from the drawer and the bottom bar.
- Items are derived from the real sources only: the task cards and the ops ledger (TaskRepository), the Actions runs (ActionsRepository) and the actual state of the pull requests the cards point at (one GraphQL query that also returns the default branch).
- Every item carries a type, a stable event identity, a source that can be opened, a priority and a confirmed/inferred marker. The order is: confirmed CI failure, then a delivery or review that waits for the owner, then a ready card without a seat.
- An open pull request is not an item by itself: its real state is read first (open, closed, merged, draft) and it only counts when the card says the work behind it is finished.
- Notifications: `flutter_local_notifications` 17.2.4 and `timezone` 0.9.4 pinned in `pubspec.yaml`; `notifications` added to `tool/android_features.txt`; `pubspec.lock` untouched.
- The plugin sits behind `NotificationBackend`; a fake backend proves the rules without a device. The app preference and the Android permission are separate, and the permission is only asked for when the owner taps.
- Deduplication: the first sync of a repository creates a silent baseline; the identity of every announced event is persisted; an event is recorded only when the notification really reached the operating system, so a missing permission or a failing plugin never loses the event and never fails the sync.
- A notification is only possible after a real read from GitHub: a cached copy is shown with the time of the last sync and never announces anything.
- 401/403/404/rate-limit and a missing token stay visible errors; only a lost connection falls back to the cached copy.
- The screen states plainly what the app cannot know: a stopped seat, an exhausted credit or the reason for a missing external update are shown as unknown, never as facts.
- Local verification with the CI Flutter version (3.47.9): analyzer without warnings or errors, 183 tests green (123 before this task), `tool/ci_android_selftest.sh` 39/39, and the Android injection checked against a real `flutter create` scaffold (valid XML, idempotent, desugaring and keep rules injected).
- Not verified: the CI gates of this pull request (filled in below once green) and the behaviour on the owner's phone (permission prompt, one new notification, no repeat after a restart).


## Current baseline
- Main includes the T-04 corrective PR #8, squash-merged as `3158bb6b06181820eb684d3a41c2e6f53fb1ccbe`.
- T-04 PR #8 head `e79305856f5e960ea5d13004b346b755ccbb9543`: Ops `48385643415`, Script check `48385643049`, Build APK `48385643570` all SUCCESS. Analyze, tests and APK build/upload passed.
- T-04 correction uses `taskCardUri`, removes the unused local, and includes URL regression tests. The duplicate-ancestor shell test was corrected.
- T-04 task card is marked done with CI evidence. Device verification remains with the owner.
- Active T-05 PR #9: `agent/seatC/T-05`; implementation code commit `d2cde88f786806f46c38f424582f2b38a225aa7d`.
- T-05 CI on that code commit: Ops `48387178081` SUCCESS; Script check `48387177001` SUCCESS; Build APK `48387178167` SUCCESS. Analyze and all tests passed, APK build and artifact upload passed, and Agent memory audit passed.
- APK artifact: `android-apk`, artifact ID `16324804981`, archive size 25,148,824 bytes. Built file: `app-release.apk`, 52M. applicationId `com.moamen.control_room`.
- APK SHA-256: `28bb5d8122bbd48ae95af4b070eb3f2e51f59e7d7ff8aad9482fdb4f334a8a86`.
- Signing certificate SHA-256: `136966601854d1bd1397841d7d5ef10f1145bd8ac71c49f8ac6812857f136233` (matches the fixed signing key used by the existing installation pipeline).
- No T-05 device verification is claimed. The owner must install the APK, verify live Actions runs, download an artifact, and open the Android share sheet.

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
- PR #8 merged as `3158bb6b06181820eb684d3a41c2e6f53fb1ccbe`; Ops, Script, Analyze, tests, APK build and artifact upload all passed on PR head `e79305856f5e960ea5d13004b346b755ccbb9543`.
- T-04 is CI-verified; device verification remains outstanding.

## T-05 — CI & Build Center: implemented and CI verified
- Real GitHub Actions runs are read from the repository selected in `AppSettings.repository`. Jobs and artifacts are read only when a run is opened; artifacts are scoped to that run.
- Reuses the existing `GitHubClient` and secure token store. No second token store, hardcoded repository, or GitHub write operations.
- Status and conclusion remain separate facts. Malformed entries are skipped rather than invented.
- Artifact download validates the exact GitHub archive endpoint, explicitly disables automatic HTTP redirects, validates the redirect destination, and never forwards Authorization to the storage host.
- Download validates ZIP signature and GitHub-reported byte size, writes into the exact Android app cache path obtained through the generated native bridge, then verifies the saved file length before reporting success.
- A real Android FileProvider/share-sheet action exposes the saved ZIP to the user. Generated Android scaffold changes are injected by `tool/ci_android.sh`; idempotence and channel/provider wiring are checked by `tool/ci_android_selftest.sh`.
- Missing-token errors are distinct from network errors. Only an actual network failure can fall back to cached runs; malformed API responses and 401/403/404/rate-limit answers remain visible errors.
- A newly created screen/controller hydrates from recent cache inside the 30-second refresh window. Manual refresh always requests the network. No background polling.
- Arabic RTL and English LTR states are wired into the real CI & Builds destination.
- PR #9 code commit `d2cde88f786806f46c38f424582f2b38a225aa7d`: Ops `48387178081`, Script `48387177001`, Build APK `48387178167` all SUCCESS. Analyze, tests, APK build/upload and Agent memory audit passed.
- APK metadata and artifact details are recorded above. Device behavior is not verified until the owner tests the APK on Android.

## Fixed constraints
- Flutter 3.47.9; applicationId `com.moamen.control_room`.
- `pubspec.lock` is frozen and untouched.
- Preserve ChangeNotifier + InheritedNotifier, existing GitHubClient/token store, Arabic/English strings and RTL/LTR.
- No backend, FCM, AI website automation, background polling, or app-side GitHub write operations in this wave. Agent-side repository delivery follows the HTTP_ONLY guide.
- Never claim device verification without direct owner evidence.

## T-03 task-card / ledger reconciliation
- T-03 implementation was already merged in PR #5; its task card incorrectly remained `in_progress` with empty evidence fields. PR #10 updates the card to `done` and records the original verified evidence, without changing application code.
- Evidence: PR #5 merged as `0ad9fab75028db6eb916fe70cfaae6652ef05784`; head `2c033f5fdd840d6204898ff360dfe2ab60b8181f`; Ops `48334839784` SUCCESS; Script check `48334838965` SUCCESS; Build APK `48334839613` SUCCESS including Analyze, tests, APK build and artifact upload.
- PR #10 task-card correction head `9b1778c81c17d7f8b4156b63f8fce69e60d046d5`. The PR memory audit requires all three handoff documents to be touched whenever a PR updates agent memory; this reconciliation is recorded here, in HANDOFF and CHANGELOG.

## T-05 task-card / ledger evidence reconciliation
- The T-05 implementation was merged in PR #9, but its task card retained the first failed Analyze attempt even after the corrective T-04 PR #8 and final green CI cycle. The task card is corrected in `chore/reconcile-T05-ledger-evidence` using the final PR #9 evidence.
- Final PR #9 head `6ec98b3e4c774bc0ba41a5590b76f4bb3e699f31`: Ops `48388266843` SUCCESS; Script check `48388266379` SUCCESS; Agent memory audit `48388266813` SUCCESS; Build APK `48388266813` SUCCESS including Analyze, tests, APK build and artifact upload.
- Post-merge main: Ops `48390236769` SUCCESS; Build APK `48390236998` SUCCESS. Merge commit `7614f69435d12b6ab07ceb35f28403bb886d36cd`.


## 2026-12-10 — T-06/T-07 execution contract
- Owner authorized continuing implementation of T-06 and T-07. The current harness has GitHub repository read/write actions but no coding-agent runner, shell-backed checkout, Dart SDK or Flutter SDK; no application code or tests were executed in this session.
- Architect contract update is prepared on `chore/sequence-T06-T07-contracts`: T-06 now explicitly owns its notification dependencies/configuration and shared app integration paths; T-07 is serialized after T-06 because both need the shared navigation/shell/strings files.
- Notification dependency versions are pinned in `pubspec.yaml` per `docs/RECIPES.md` (`flutter_local_notifications` 17.2.4, `timezone` 0.9.4). `pubspec.lock` remains frozen and must not be edited. Android remains generated in CI; enable the existing `notifications` injection through `tool/android_features.txt`.
- T-06 must establish a silent first-sync baseline, deduplicate notification event IDs across restarts, and never make sync fail because notification permission/plugin delivery failed. No background service, FCM, or GitHub writes.
- This was the original contract checkpoint and is superseded by the T-07 execution checkpoint above. T-07 is active without an anonymous seat assignment, per the owner's sequencing decision.


## 2026-12-11 — Seat orchestration and template bootstrap rollout closed
- Owner confirmed the Control Room APK works on device: IN PROGRESS state visible, Tasks pull-to-refresh updates, all main sections present, and switching to other repositories works. T-08 acceptance is complete; PR #19 merged by owner.
- Flutter-App-Template PR #19 merged by owner. Post-merge main commit `dbfc590ae2e904d2efba06117ac60d95010e4b11`: Ops and Build APK SUCCESS.
- Flutter-Android-Build PR #33 merged as `eaf231be7719e87f07d6e83885cb2ff9b13a6c26`; PR #34 merged as `8454a3b0ab50dfc6a7d419214f9b89ab326fd920`.
- PR #34 head `45845a4c5fd39c2e042bf12ae217a38087ee4473` passed Gateway vs template copies, 43 Ops self-tests, Android smoke workflow and signing assertions.
- Verified byte-identical SHA for `.agent/HTTP_ONLY.md` across gateway/template/Control Room: `2784afa671355eddcf3cce27f57566e727605af5`. Verified byte-identical anonymous seat registry SHA across all three: `f7a48aaa5f32b511ad41f01d2cdbd5c8da1a57c9`.
- Gateway seat prompts now enforce Engineering in Charge first, Flutter CI/Design/Agent Orchestration by task, and HTTP_ONLY when shell/git are unavailable. `init_agent.py` copies HTTP_ONLY into each new app; gateway README indexes the HTTP_ONLY path.
- Verification boundary: CI proves template and reusable workflow builds; the new-app `Initialize App` workflow has not yet been dispatched against a throwaway generated repository. Do that on the first real new app after the owner supplies package_name and launcher_label, before any APK build/install.
