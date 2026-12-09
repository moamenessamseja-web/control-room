# IMPLEMENTATION_STATE.md — checkpoint 2026-12-09

## Current baseline (owner-confirmed merge)
- T-03 PR #5 is merged into main; PR #7 describes its main baseline as `0ad9fab75028db6eb916fe70cfaae6652ef05784`.
- T-04 integration PR #7 is merged into main as `fc851ac8cd99df57237b17263cb63b20e38545dd` (owner confirmed merge).
- T-04 CI on merge commit: Ops run `48371546877` SUCCESS; Build APK run `48371546410` FAILURE.
- Failure is confirmed in the Build APK job: `flutter analyze` failed at `lib/features/seats/seats_page.dart:44` because `_defaultBranch` is unused. The same file escapes the interpolation in the task-card URL (`\$_defaultBranch`), so the URL would contain the literal variable text. Correct the interpolation and add a regression test in a separate T-04 follow-up; do not hide this pre-existing failure inside T-05.
- The owner manually downloaded the APK built from T-03 commit `2c033f5fdd840d6204898ff360dfe2ab60b8181f`; this does NOT verify T-04. No successful APK build from `fc851ac` is established.
- T-09 remains device-confirmed for live GitHub connectivity using the previously saved token.

## Verified T-09 root cause and resolution
- Android scaffold is generated in CI; Flutter 3.47.9's generated main manifest omitted `android.permission.INTERNET`.
- PR #4 injects INTERNET idempotently and tests presence, XML validity and no duplication.
- CI on PR #4 head `cbda05e7a61227fa0c91925bf3e1e952825e02d8`: Script check #18 (`48324980820`), Ops #22 (`48324981819`), Build APK #23 (`48324982428`) all SUCCESS.
- Owner confirmed GitHub connection on device using the already-saved token.

## T-02
- Secure token storage, GitHub client, settings UI and tests merged in PR #3.
- GitHubClient exposes read-only GraphQL queries and REST GET requests, pins authenticated requests to api.github.com, and maps auth/rate-limit/network errors.
- Token remains in flutter_secure_storage only; never log or expose it.

## T-03 — merged
- PR #5 merged; main baseline referenced by PR #7: `0ad9fab75028db6eb916fe70cfaae6652ef05784`.
- Added pure-Dart task-card/front-matter parser, TaskCard model, ops-ledger parser, GitHub task reads, SharedPreferences cache/offline fallback, grouped task list/detail screen, Arabic/English strings and navigation.
- Explicit card state takes precedence over a potentially stale generated ledger; inferred dependency states are labelled; missing evidence remains Unknown/Needs Review.
- PR #5 head `2c033f5fdd840d6204898ff360dfe2ab60b8181f`: Build APK `48334839613`, Ops `48334839784`, Script check `48334838965` all SUCCESS. Owner manually downloaded the APK from this commit. Do not claim device behavior beyond the owner's report.

## T-04 — merged, follow-up required
- PR #6 implemented local anonymous seat mappings and evidence-only handoff composition, copy/open/manual fallback, task-card opening and local acknowledgement.
- PR #7 integrated T-04 onto main as `fc851ac8cd99df57237b17263cb63b20e38545dd`.
- Ops passed; Build APK failed during Analyze due to the unused `_defaultBranch` field. Its intended use is escaped in the task-card URL string, so the bug also affects opening the card.
- Follow-up PR #8 is open on `agent/seatD/T-04` to correct default-branch interpolation and add a pure-Dart regression test. Latest card metadata commit: `e5ec84acde83a6d064bf9c058e3c866f985b701c`; CI runs are not yet visible. T-04 remains not CI-verified on main and not device-verified.

## Active task: T-05 — CI & Build Center
- Branch: `agent/seatC/T-05`, created from main after T-04 merge.
- Task-card/plan setup commits: `0d32f3eebd133eae9aa1508f2af95a03ffa8d38f` and `7d1eacae36e3ec2b66493519dffafe19b9f49617`.
- T-05 card defines real Actions workflow runs, jobs/log links, run artifacts, secure redirect-aware ZIP download, explicit fallback, and refresh throttling. Lane includes the CI feature/data layer plus shell/localization integration and tests.
- Implementation has NOT started. The branch inherits the known T-04 analyzer failure from main; fix that in a separate T-04 follow-up and merge main into the T-05 branch before final PR verification.
- GitHub access stays read-only. Fine-grained token needs Actions: read for private repository Actions data. No dispatch/rerun/cancel/merge/write methods.

## Fixed constraints
- Flutter 3.47.9; applicationId `com.moamen.control_room`; do not change.
- `pubspec.lock` is frozen; do not edit it.
- Preserve ChangeNotifier + InheritedNotifier, existing GitHubClient/token store, Arabic/English strings and RTL/LTR.
- No backend, FCM, AI website automation, background polling, or GitHub write operations in this wave.
- Never claim CI green, artifact download, or device verification without direct evidence.
