## 2026-12-11 — Seat governance and template bootstrap hardening merged
- Gateway PR #33 merged: canonical full HTTP_ONLY profile is now in gateway main and byte-identical to Template and Control Room.
- Gateway PR #34 merged: anonymous seat registry/order drift guard, longest-active cooldown logic, same-invocation failover, owner-confirmed `--clear`, generated prompt start gate, and HTTP_ONLY provisioning in `init_agent.py`.
- Gateway CI on exact tested head `45845a4c5fd39c2e042bf12ae217a38087ee4473`: Ops self-test 43/43, drift-check, actionlint, audit fixtures, HTTP_ONLY bootstrap regression, debug/release smoke builds and signing assertions all SUCCESS.
- Template PR #20 merged: corrects AGENTS.md to rely on gateway-managed HTTP_ONLY copying/indexing and forbids duplicate manual insertion. Script check, Ops gate, agent memory audit and Build APK passed.
- Not claimed: actual GitHub template repository generation, workflow_dispatch of Initialize App, or live probes of external AI seats; these require owner-only inputs/actions not exposed in this connector session.

# CHANGELOG.md — implemented changes and evidence

## 2026-12-11 — T-08 owner device acceptance
- Owner confirmed the installed canonical post-ledger APK works on device: app opens, `IN PROGRESS` appears, pull-to-refresh updates Tasks, all main sections are present, and other repositories load and work.
- T-08 is reconciled to `done` in its task card. This records only the owner-reported checks; notification delivery/deduplication and every CI/artifact edge case remain unclaimed.
- Next work is documented in HANDOFF: gateway seat lifecycle governance, then template clone/onboarding hardening for HTTP_ONLY and the required skills.

## 2026-12-10 — T-08 merged; post-ledger release artifact verified
- PR #17 merged as `16af8bc23175da1c1d7b9a978581a9b6c243dfb7`; PR head `c657bb4a0837518abfde17b6bbbcd1802ee3ad4f`.
- Version `1.0.1+2`; applicationId `com.moamen.control_room`; Flutter `3.47.9`; `pubspec.lock` unchanged.
- PR CI: Ops Gate `48578995904`, Script `48578995138`, Agent Memory Audit, Analyze, 197 tests, PR APK build/upload all SUCCESS. PR artifact `16422026729` is early validation only.
- Post-merge Ops run `48580081129`: ledger publication SUCCESS. Dependent `Release APK (after ledger)` job `149271216587` then passed Analyze, 197 tests, build and artifact upload.
- Canonical artifact `android-apk-post-ledger` ID `16422436633`; archive 25,995,009 bytes; digest `sha256:eb743231e4123dbaac54d5ac11d394d22df5b3a824abf41b26d910fa9b467fc3`.
- APK `app-release.apk`, 54 MB; SHA-256 `3e16b80b63dc0a88bece093f5035a27f270355c2acdd82113a431541995f8042`; signer SHA-256 `136966601854d1bd1397841d7d5ef10f1145bd8ac71c49f8ac6812857f136233`.
- Owner device/UX validation remains pending; T-08 is intentionally IN PROGRESS.

## 2026-12-10 — T-08 release and deterministic post-ledger APK
- T-07 PR #15 merged as `4e254c9c65aed1fde6342831809aad9d62e7588e`; its task-card reconciliation PR #16 merged as `426112528f1b4cfab1e177db5c6be1b6e7195d05`.
- Post-merge Ops run `48577318000` published the generated ledger. Verified state: T-07 DONE; T-08 READY.
- T-08 release candidate changes: `pubspec.yaml` version `1.0.1+2`; new Arabic `docs/RELEASE.md`; Ops workflow job `release-apk` depends on the `ledger` job and runs only after successful post-merge ledger publication.
- Canonical release artifact name: `android-apk-post-ledger`. Standard PR Build APK remains early validation; standard main Build APK runs concurrently with Ops and must not be treated as the final install artifact.
- The new dependent release job is pending verification on the first merged T-08 commit. No device validation is claimed; owner test report remains required.

## 2026-12-10 — T-07 merge and task-card reconciliation
- Ops contract identity for this reconciliation PR: T-07.
- PR #15 (T-07) merged into main as `4e254c9c65aed1fde6342831809aad9d62e7588e`; final PR head `e06605716485ce14b6bfaeaf3e7460bad842831f`.
- Final PR-head CI: Ops `48566547531` SUCCESS; Script `48566546671` SUCCESS; Agent memory audit, Flutter Analyze, all 197 tests, Release APK build and artifact upload SUCCESS (Build run `48566547410`).
- Owner manually installed the T-07 APK. Artifact `android-apk` ID `16415997504`; applicationId `com.moamen.control_room`; app-release.apk 54 MB; SHA-256 `e196a0dd451ae8a8b0d60760e2020747fa4c3a0d9767500ec96f0300ff197298`; signer SHA-256 `136966601854d1bd1397841d7d5ef10f1145bd8ac71c49f8ac6812857f136233`.
- Post-merge Ops run `48573138057` succeeded before this task-card correction was merged; it therefore correctly left T-07 IN PROGRESS and T-08 WAITING. This PR updates the source task card to `done` and records final evidence. The generated `ops-ledger` is not edited.
- After this reconciliation PR merges, a fresh Ops run must regenerate the ledger. T-08 must not start until that generated ledger explicitly marks it READY.
- No application code changed in this reconciliation PR. The owner manually installed the T-07 APK; T-08 still owns the release version bump, release notes, release APK artifact and owner device report.

## 2026-12-10 — T-07 implementation checkpoint (CI green)
- Replaced `.agent/HTTP_ONLY.md` with an exact copy of the complete HTTP-only gateway profile supplied in the project sources; its Git blob SHA matches the source file.
- T-07 adds repository/branch/commit/open-PR browsing, explicit pagination, live PR state details, and activity sourced from the generated ledger and optional seat-failure log.
- T-07 corrects kickoff handoff: confirmed READY cards build a kickoff from the verbatim task body, lane and acceptance criteria without requiring `resume_hint`; IN PROGRESS still requires it. Inferred readiness is not sufficient; WAITING/BLOCKED/DONE cannot be handed off.
- Fake-transport, handoff regression and shell navigation tests were added; activity rows display source status, seat, date and result.
- First PR #15 run `48564477354` exposed a missing `StorageTaskCache` import; the correction is included in head `d5d369ea97b78fd7671d5f26eb138e44bd95d8f2`.
- Corrected head passed Ops, Script, Agent audit, Analyze, all 197 tests, Release APK build and upload. Build run `48565089082`; APK artifact ID `16414129345`. Physical-device installation remains owner verification.

## 2026-12-09
- T-04 corrective PR #8 merged as `3158bb6b06181820eb684d3a41c2e6f53fb1ccbe`. On head `e79305856f5e960ea5d13004b346b755ccbb9543`, Ops `48385643415`, Script `48385643049` and Build APK `48385643570` all passed, including Analyze, tests, APK build and artifact upload.
- T-05 PR #9 code commit `d2cde88f786806f46c38f424582f2b38a225aa7d`: Ops `48387178081`, Script `48387177001`, Build APK `48387178167` all SUCCESS. Analyze, tests, APK build/upload and Agent memory audit passed.
- T-05 CI & Build Center reads real Actions runs/jobs/artifacts; preserves status/conclusion; uses the existing GitHub client/token; validates archive URL, redirects, ZIP signature and size; never forwards Authorization to external storage; verifies local file writes; and offers an Android FileProvider share sheet.
- T-05 refresh hydrates cache inside the 30-second window, supports manual refresh, distinguishes missing token from network failure, and only uses cached fallback for actual network failures. No background polling or GitHub writes.
- T-05 Android native bridge is injected into generated scaffold through `tool/ci_android.sh` and guarded by `tool/ci_android_selftest.sh`. No pubspec dependency was added and `pubspec.lock` remains untouched.
- T-05 APK: artifact `android-apk` ID `16324804981`; file `app-release.apk`, 52M; applicationId `com.moamen.control_room`; APK SHA-256 `28bb5d8122bbd48ae95af4b070eb3f2e51f59e7d7ff8aad9482fdb4f334a8a86`. Device verification remains outstanding.
- T-03 PR #5 merged; head `2c033f5fdd840d6204898ff360dfe2ab60b8181f` passed Build APK/Ops/Script and owner manually downloaded its APK.
- T-09 Android INTERNET permission fix merged in PR #4; CI passed and owner confirmed GitHub connectivity on device.

- T-03 ledger-state reconciliation prepared in PR #10: corrected the stale task card from `in_progress` to `done`, populated PR/head/CI/evidence from PR #5 and its successful original CI. This is documentation-only; no application code changed. PR #10 head `9b1778c81c17d7f8b4156b63f8fce69e60d046d5`.

- T-05 task-card ledger evidence corrected in `chore/reconcile-T05-ledger-evidence`: final PR #9 CI was green across Ops, Script check, Agent memory audit, Analyze, tests, APK build and artifact upload; post-merge main Ops and Build APK also passed. This removes stale text claiming the final build remained broken.


## 2026-12-10
- Prepared an architect-only contract update on `chore/sequence-T06-T07-contracts`: expanded T-06's lane for notification packages, Android feature injection, app startup and shared navigation/localization integration; strengthened acceptance criteria for silent baseline, durable deduplication and honest sync failures.
- Serialized T-07 behind T-06 and expanded T-07's lane to include the shared navigation/shell/strings integration and dedicated activity tests.
- Documentation/coordination only. No application code changed; no analyzer, test, APK, or device verification was performed.

- T-06 implemented on `agent/seatA/T-06` from main `99f1c75`: a real Inbox screen wired into the shell, built from the task cards, the ops ledger, the Actions runs and the actual state of the pull requests, ordered by confirmed CI failure, owner decision and ready card without a seat.
- T-06 notifications: `flutter_local_notifications` 17.2.4 and `timezone` 0.9.4 pinned, `notifications` added to `tool/android_features.txt`, the plugin behind an injectable backend, the app preference separated from the Android permission, and the permission asked for only on a tap.
- T-06 deduplication: the first sync creates a silent baseline, the identity of every announced event is persisted across restarts, and a failed permission or a failing notification never fails the sync and never loses the event.
- T-06 honesty: a cached copy is shown with the time of the last sync and never announces anything; 401/403/404/rate-limit and a missing token stay visible errors; the screen says what the app cannot know about a seat, a credit or a missing external update.
- T-06 local evidence: Flutter 3.47.9 analyzer clean (no warnings or errors), 183 tests green, `tool/ci_android_selftest.sh` 39/39, and the Android injection verified against a real `flutter create` scaffold.


## 2026-12-10 — T-06 merge and ledger reconciliation
- PR #13 merged into main as `336f74fdfbb4ff34cae2d86b3421e14cbbd6c91b`; implementation head `357d9913823fef19efa6b7d854ee75211faba45d`.
- PR-head CI: Ops `48533377048`, Script check `48533376248`, Build APK `48533377168` — all SUCCESS on the same head.
- Post-merge main: Ops `48537040843` and Build APK `48537040761` — both SUCCESS on the merge commit.
- Corrected T-06 front matter from `in_progress` to `done`, with PR/head/CI evidence. The generated LEDGER is not edited; the post-merge Ops run must regenerate it.
- Owner confirmed APK download. Device verification of notification permission, delivery and deduplication after restart remains outstanding.
- This PR is a documentation/state reconciliation only; no application code or tests changed.
