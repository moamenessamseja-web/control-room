# Changelog — completed implementation only

## 2026-12-09
- T-02 implemented on `agent/seatA/T-02`: secure token adapter, injectable HTTP transport, read-only GraphQL/REST client, API error/rate-limit handling, bilingual settings screen, AppShell integration and regression tests.
- CI run 48312169978 initially exposed two isolated widget tests missing a Scaffold host. Test harness corrected; no production-code failure was identified.
- CI run 48312716121 SUCCESS on code commit `601abda01d53931888a8db58977a71cba7300199`: analyzer passed, 28 tests passed, release APK built and uploaded, Ops contract gate passed, Script check passed, agent-memory audit passed.
- APK: `app-release.apk`, 50 MB, package `com.moamen.control_room`, SHA-256 `6ee7c30feff8ae5939fd66c50058e61d6de4301768b31143de68e2124c770d8e`. Artifact name: `android-apk`.
- Direct dependency versions resolved and pinned: `flutter_secure_storage 9.2.4`, `http 1.5.0`. `pubspec.lock` remained untouched.
- Owner device verification and PR merge are still pending.
