# CHANGELOG.md — implemented changes and evidence

## 2026-12-09
- T-04 corrective PR #8 merged as `3158bb6b06181820eb684d3a41c2e6f53fb1ccbe`. On head `e79305856f5e960ea5d13004b346b755ccbb9543`, Ops `48385643415`, Script `48385643049` and Build APK `48385643570` all passed, including Analyze, tests, APK build and artifact upload. No owner-device verification claimed.
- T-05 CI & Build Center implemented on `agent/seatC/T-05` (PR #9): real Actions runs/jobs/artifacts; exact-run association; read-only GitHub integration; secure redirect-aware ZIP download; explicit no-follow HTTP requests; archive URL/ZIP signature/size checks; no Authorization forwarded to external storage; verified local write; native FileProvider share sheet; cache hydration and 30-second refresh throttle; explicit no-token/offline/API-error states; Arabic/English UI.
- T-05 native sharing is injected into generated Android scaffolding by `tool/ci_android.sh` and covered by `tool/ci_android_selftest.sh`. No new pubspec dependency; `pubspec.lock` untouched.
- Latest T-05 code head before this documentation checkpoint: `e5cbcc90a889d4f5e4655f8f8275580241d11191`. Build APK run `48386442998` was in progress; Ops `48386443911` and Script check `48386442719` were pending. No T-05 APK/device verification claimed.
- T-03 PR #5 merged; head `2c033f5fdd840d6204898ff360dfe2ab60b8181f` passed Build APK/Ops/Script and owner manually downloaded its APK.
- T-09 Android INTERNET permission fix merged in PR #4; CI passed and owner confirmed GitHub connectivity on device.
