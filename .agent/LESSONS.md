# LESSONS.md — evidence-based findings

No red CI build or reproduced platform failure has occurred for T-02 yet.

## Review notes
- `pubspec.lock` is explicitly frozen by `.ops/frozen.txt`; new direct dependencies are declared in `pubspec.yaml`, and CI's `flutter pub get` resolves them without committing the lockfile.
- Do not treat source review as Dart analysis or a successful APK build.
