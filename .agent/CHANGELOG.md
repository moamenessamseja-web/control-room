# Changelog — completed implementation only

## 2026-12-09
- T-02 implemented on `agent/seatA/T-02` and merged through PR #3 at `e2694657665e2391c8e83d7940e4bbd6ca057048`: secure token adapter, injectable HTTP transport, read-only GraphQL/REST client, API error/rate-limit handling, bilingual settings screen, AppShell integration and regression tests.
- T-02 CI run 48312716121 SUCCESS on code commit `601abda01d53931888a8db58977a71cba7300199`: analyzer, 28 tests, APK build/upload, Ops and Script check passed.
- Owner tested APKs from `601abda` and `e269465`; both failed the live GitHub connection test. This exposed a missing device-level verification gap.
- T-09 implementation: `tool/ci_android.sh` now injects INTERNET into the generated main Android manifest; `tool/ci_android_selftest.sh` verifies presence, XML validity and idempotency.
- T-09 PR #4 opened. CI verification is pending; the new APK has not yet been confirmed on the owner's device.
- Earlier APK: package `com.moamen.control_room`, SHA-256 `6ee7c30feff8ae5939fd66c50058e61d6de4301768b31143de68e2124c770d8e`. Do not treat it as a working GitHub-connected build.
- Direct dependencies remain pinned: `flutter_secure_storage 9.2.4`, `http 1.5.0`. `pubspec.lock` remains untouched.
