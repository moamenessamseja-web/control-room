# LESSONS.md — evidence-based findings

## L1. Settings widget tests fail with "No Material widget found"
- Cause: the feature page was mounted directly under `MaterialApp` in isolated widget tests, but production mounts it inside the app's `Scaffold`.
- Evidence: CI run 48312169978 — analyzer passed; two settings widget tests failed during TextField construction with the missing Material ancestor.
- Fix: wrap the tested page in `Scaffold(body: SettingsPage(...))`, matching the production host. Existing AppShell navigation test already passed.
- Regression guard: both success and unauthorized widget tests use the same Scaffold host.

## Review notes
- `pubspec.lock` is explicitly frozen by `.ops/frozen.txt`; direct dependencies are pinned in `pubspec.yaml`, and CI resolves them with `flutter pub get`.
- Do not treat source review or analyzer success as passing widget tests or a successful APK build.
