# IMPLEMENTATION_STATE.md — checkpoint 2026-12-09 (T-05 implemented, CI pending)

## Current baseline (owner-confirmed merge)
- T-03 PR #5 is merged into main; PR #7 describes its main baseline as `0ad9fab75028db6eb916fe70cfaae6652ef05784`.
- T-04 integration PR #7 is merged into main as `fc851ac8cd99df57237b17263cb63b20e38545dd` (owner confirmed merge).
- T-04 CI on merge commit: Ops run `48371546877` SUCCESS; Build APK run `48371546410` FAILURE.
- Failure is confirmed in the Build APK job: `flutter analyze` failed at `lib/features/seats/seats_page.dart:44` because `_defaultBranch` is unused. The same file escapes the interpolation in the task-card URL, so the URL would contain the literal variable text. The correction is open in PR #8 (`agent/seatD/T-04`, head `e5ec84acde83a6d064bf9c058e3c866f985b701c`); it is not mixed into T-05.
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

## T-04 — merged, follow-up still open
- PR #6 implemented local anonymous seat mappings and evidence-only handoff composition, copy/open/manual fallback, task-card opening and local acknowledgement.
- PR #7 integrated T-04 onto main as `fc851ac8cd99df57237b17263cb63b20e38545dd`.
- Ops passed; Build APK failed during Analyze due to the unused `_defaultBranch` field. Its intended use is escaped in the task-card URL string, so the bug also affects opening the card.
- Follow-up PR #8 (`agent/seatD/T-04`, head `e5ec84acde83a6d064bf9c058e3c866f985b701c`) removes the escaped interpolation and adds a pure-Dart URL helper with a regression test. On its own head it still fails: Analyze reports `unused_local_variable` for `ownerAndName` at `lib/features/seats/seats_page.dart:227`, and the Agent memory audit requires `.agent/IMPLEMENTATION_STATE.md`, `HANDOFF.md` and `CHANGELOG.md` to change in that PR. Both are T-04 work, not T-05 work.
- A separate pre-existing defect was found on main: the seats page shows the seat id twice (title and subtitle), so `find.widgetWithText(ListTile, 'seatA')` counted one tile twice and the existing shell test failed on `fc851ac` too. The assertion in `test/shell_test.dart` (inside the T-05 lane) now counts the tile by its title instead of by any text it contains; the seats page itself is untouched.

## T-05 — CI & Build Center: implemented on `agent/seatC/T-05`
- Real GitHub Actions data only: `GET /repos/{owner}/{repo}/actions/runs` for the list, and `/jobs` plus `/artifacts` for the run that is opened. No dispatch, rerun, cancel or any write.
- The existing `GitHubClient`, `GitHubTokenStore` and `AppSettings.repository` are reused; there is no second token store and no hardcoded repository.
- Status and conclusion stay two different facts. A malformed entry is skipped, never invented.
- Artifact download: the ZIP is requested through the REST archive URL with the token, the redirect is inspected, the destination must be HTTPS on a known GitHub storage host (or the Azure blob host), the signed URL is then requested WITHOUT the Authorization header, and the local write is verified by size before a success is reported. A failure shows the reason plus the official GitHub link and manual instructions; a redirect alone is never reported as a download.
- Refresh: the list is fetched when the screen opens and on pull-to-refresh only, at most one automatic fetch per 30 seconds per repository (the window lives in the cache), with the last successful data cached and shown with an honest "cached" banner when the network fails. A 401/403/404/rate-limit answer is shown as an error and is never hidden behind the old copy.
- UI: the CI & Builds destination shows the real screen with empty, no-repository, unauthorized, forbidden, rate-limited, not-found, network, format and expired-artifact states, in Arabic RTL and English LTR.
- Local evidence with the same Flutter version CI uses (3.47.9): `flutter analyze --no-fatal-infos` reports no issue in the T-05 lane, and `flutter test` passes 121 tests (5 new files under `test/ci/` plus the updated `test/shell_test.dart`). The only analyzer warning in the repository is the inherited T-04 one in `lib/features/seats/seats_page.dart`.
- Local cross-check (not pushed): main + the PR #8 seats correction + T-05 analyzes without warnings and passes 123 tests, so the repository is green once PR #8 lands and the repository is synchronized with main.
- PR #9 is open (head `4a68c2817d49e65993c64c92fa3e5a3242b00b49`). CI on that head: Ops gate run `48380989316` SUCCESS, Script check run `48380988129` SUCCESS, Agent memory audit run `48380989397` SUCCESS, Build APK run `48380989397` FAILURE. The Build APK failure is the inherited T-04 analyzer warning at `lib/features/seats/seats_page.dart:44`; the CI analyze output contains no warning or error from any T-05 file, and the test step did not run because analyze failed first.
- What is still needed: PR #8 must fix its own two failures (an unused local at `lib/features/seats/seats_page.dart:227` and the three `.agent/` handoff docs missing from that PR), the owner merges it, then main is synchronized into `agent/seatC/T-05` and CI is re-read. After that the Build APK is expected to build the APK; the owner still has to install it and confirm a real run list and a real artifact download on the phone.

## Fixed constraints
- Flutter 3.47.9; applicationId `com.moamen.control_room`; do not change.
- `pubspec.lock` is frozen; do not edit it. (`flutter pub get` completes it locally; the committed file is restored before every commit.)
- Preserve ChangeNotifier + InheritedNotifier, existing GitHubClient/token store, Arabic/English strings and RTL/LTR.
- No backend, FCM, AI website automation, background polling, or GitHub write operations in this wave.
- Never claim CI green, artifact download, or device verification without evidence.
