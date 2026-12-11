# LESSONS.md — evidence-based findings

## L1. Settings widget tests need the production Material host
- Symptom: settings widget tests failed with "No Material widget found".
- Cause: the feature page was mounted directly under MaterialApp, unlike production's Scaffold host.
- Fix/guard: wrap the test page in Scaffold; keep success and unauthorized tests on the same host.

## L2. Generated Android scaffold can omit INTERNET from the release manifest
- Symptom: Android release APK installs, but authenticated HTTP requests fail despite device connectivity.
- Cause: android/ is generated in CI and Flutter's generated main manifest omitted android.permission.INTERNET.
- Fix/guard: inject INTERNET idempotently through tool/ci_android.sh; self-test presence, valid XML and no duplication.

## L3. Escaped Dart interpolation can break a URL and hide an unused-field warning
- Symptom: T-04 Analyze failed because _defaultBranch was unused, while the URL contained the literal variable name.
- Cause: the dollar interpolation was escaped inside the Dart string.
- Fix/guard: isolate URL construction in pure taskCardUri(), use the actual default branch and test a branch containing '/' plus invalid inputs.

## L4. Ancestor finders can count one widget more than once
- Symptom: the seats navigation test expected one ListTile but found two matches for seatA.
- Cause: the same tile exposes the seat id in both title and subtitle; an ancestor finder can return the same ancestor for both text matches.
- Fix/guard: assert page-owned content (S.seatsIntro) instead of counting ancestors by repeated child text.

## L5. HTTP clients may follow redirects unless explicitly disabled
- Symptom: a downloader's redirect allowlist can be bypassed if the HTTP layer follows the redirect before returning the response.
- Cause: http.Request.followRedirects defaults to true.
- Fix/guard: set followRedirects=false and test that the original 302 is returned; only then validate the destination and issue a second request without Authorization.

## L6. A refresh throttle must not produce a blank newly-created screen
- Symptom: a new controller sees a recent refresh timestamp and skips the request, but has no in-memory snapshot to render.
- Cause: the throttle was checked before hydrating the controller from persistent cache.
- Fix/guard: read the cached snapshot inside the throttle window and test reopening with a new controller.

## L7. Missing credentials are not an offline network failure
- Symptom: a missing token could be treated as a network outage and silently show stale cached Actions data.
- Cause: both cases used statusCode 0.
- Fix/guard: only the explicit network error message permits cache fallback; missing-token state has its own error kind and localized message.

## L8. Native Android edits vanish when android/ is generated in CI
- Symptom: local native edits are absent from the APK build.
- Cause: the workflow creates android/ from scratch.
- Fix/guard: inject FileProvider, Kotlin channel and app-cache path through tool/ci_android.sh; test idempotence and generated files in tool/ci_android_selftest.sh.

## L9. Reuse the adapter from its defining feature, not its interface's feature
- Symptom: T-07 Analyze failed because `StorageTaskCache` was undefined in ActivityPage.
- Cause: `TaskCache` and `TaskRepository` live in the tasks feature, but the app's shared `StorageTaskCache` adapter is defined in `features/inbox/inbox_caches.dart`.
- Fix/guard: import the actual adapter definition and reuse the same `AppSettings.storage`; when reusing an existing adapter, locate its defining file instead of inferring its location from the interface.

## L10. A main-branch APK can race the generated Ops ledger
- Symptom: the Ops ledger job and the standard main-push APK build start as separate workflows. Ops is fast; the APK takes several minutes. The APK artifact can finish before the ledger is published, so an owner installing it immediately may inspect the previous ledger state.
- Cause: `.github/workflows/ops.yml` and `.github/workflows/build-apk.yml` were independent workflows triggered by the same main push; no dependency connected ledger publication to the final install artifact.
- Fix/guard: keep PR APK builds for early validation, but add a canonical release APK job to Ops with `needs: [ledger]`. Name its artifact `android-apk-post-ledger`; only that artifact is the post-merge install candidate. Verify the job starts after the ledger job succeeds on every release.


## L11. Handoff prompts must repeat the engineering start gate
- Symptom: multiple agents skipped Engineering in Charge and Flutter CI despite those skills existing in the gateway.
- Cause: the seat router's generated prompt only named target `AGENTS.md`, language policy and task card; it did not explicitly require the gateway start sequence.
- Fix/guard: generated prompts now require gateway `.agent/README.md` and Engineering in Charge first, then activate Flutter CI, Design and Agent Orchestration by task type. HTTP-only seats must follow `.agent/HTTP_ONLY.md`.

## L12. HTTP-only template generation must initialize app identity before the first build
- Symptom: an API-only clone could be created but had no shell path to run `tool/rename_app.sh`; its package name/applicationId could remain the template identity.
- Cause: the old HTTP_ONLY procedure created a repository and continued to branch/PR steps without an HTTP-only rename mechanism.
- Fix/guard: the template adds a feature-branch-only `Initialize App` workflow that runs the same validated rename script; the HTTP_ONLY profile dispatches it and verifies the resulting branch HEAD before any APK build/install.

## L13. Seat cooldowns must preserve the longest active failure window
- Symptom: a later short timeout/429 could make a seat eligible while an earlier daily-limit cooldown was still active.
- Cause: routing considered only the most recent failure record; recording a failure also did not refresh the in-memory list before selecting the next seat.
- Fix/guard: router now takes the maximum remaining cooldown across failures after the latest explicit success, reloads the log after `--record`, and routes away in the same invocation. `--clear` records an owner-confirmed success; it does not infer seat health.

## L14. Seat identity and seat order are separate concerns
- Symptom: registry copies could drift across gateway, template and app, or tempt contributors to store model names/capabilities beside seat IDs.
- Cause: the gateway asset used a shorter JSON shape than the app copies and no CI check compared all copies and the Dart seat order.
- Fix/guard: `assets/seats.json` is the canonical anonymous registry; drift-check compares template and Control Room copies plus `SeatRegistry.seatIds`. Owner-to-model mapping and private launch URLs remain outside GitHub.


## L15. HTTP_ONLY must be provisioned, not merely referenced, by agent bootstrap
- Symptom: AGENTS.md and generated handoff instructions could tell a new HTTP-only seat to read `.agent/HTTP_ONLY.md`, while `init_agent.py` copied only the regular memory templates and did not create that file.
- Cause: HTTP_ONLY lived at the gateway root, outside `assets/agent-templates/*.md`; the README index change alone did not provision the file.
- Fix/guard: `init_agent.py` now copies the canonical gateway `.agent/HTTP_ONLY.md` into a newly bootstrapped project; the agent README template indexes it. The gateway smoke test bootstraps a clean temporary project and asserts file existence, byte identity, index presence and zero audit errors. Existing target files are never overwritten.
