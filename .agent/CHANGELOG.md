# Changelog — completed implementation only

## 2026-12-09
- T-02 implemented and merged through PR #3 at `e2694657665e2391c8e83d7940e4bbd6ca057048`: secure token adapter, injectable HTTP transport, read-only GraphQL/REST client, API error/rate-limit handling, bilingual settings screen, AppShell integration and regression tests.
- T-02 CI run 48312716121 SUCCESS on code commit `601abda01d53931888a8db58977a71cba7300199`: analyzer, 28 tests, APK build/upload, Ops and Script check passed.
- T-09 fixed the missing INTERNET permission in Flutter 3.47.9's generated main Android manifest. The CI pre-build script injects it idempotently; self-test validates presence, XML and no duplication.
- T-09 PR #4 CI: Script check #18, Ops #22, Build APK #23 all SUCCESS on `cbda05e7a61227fa0c91925bf3e1e952825e02d8`.
- Owner installed the PR #4 APK over the previous app and confirmed GitHub connection succeeded with the already-saved token. PR #4 merged to main as `a1c26e29fb2c92b12a12e435f4716f48539235cd`.
- Package remains `com.moamen.control_room`; `pubspec.lock` untouched.
