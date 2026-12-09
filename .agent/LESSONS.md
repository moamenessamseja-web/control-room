# LESSONS.md — evidence-based findings

## L1. Settings widget tests fail with "No Material widget found"
- Cause: the feature page was mounted directly under `MaterialApp` in isolated widget tests, but production mounts it inside the app's `Scaffold`.
- Evidence: CI run 48312169978 — analyzer passed; two settings widget tests failed during TextField construction with the missing Material ancestor.
- Fix: wrap the tested page in `Scaffold(body: SettingsPage(...))`, matching the production host. Existing AppShell navigation test already passed.
- Regression guard: both success and unauthorized widget tests use the same Scaffold host.

## L2. Generated Android scaffold can omit INTERNET from release manifest
- Symptom: Android release APK installs and renders, but authenticated HTTP requests fail with the generic network message even while the device has internet.
- Cause: `android/` is generated in CI, so local/native edits are not retained. Flutter's generated main manifest does not declare `android.permission.INTERNET`; debug-only manifest permissions can mask this during development.
- Evidence: inspected Flutter's generated app manifest template and this repository's `tool/ci_android.sh`; the latter previously injected notification permissions only.
- Fix: inject INTERNET idempotently into the generated main manifest before Gradle builds.
- Regression guard: `tool/ci_android_selftest.sh` checks presence, valid XML and no duplicate after a second run.

## Review notes
- `pubspec.lock` is explicitly frozen by `.ops/frozen.txt`; direct dependencies are pinned in `pubspec.yaml`, and CI resolves them with `flutter pub get`.
- Do not treat source review or analyzer success as passing widget tests or a successful APK build.
