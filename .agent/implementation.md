# implementation.md — feature inventory

Statuses: **Verified complete** · **Implemented, not yet verified** · **Partially implemented** · **Not started** · **Blocked** · **Deferred by product decision**.

| Area | Status | Evidence / limits |
|---|---|---|
| App identity and shell (T-00/T-01) | Implemented, not yet verified | CI green per ops ledger; owner device confirmation not recorded. |
| Secure GitHub token storage (T-02) | Verified complete (CI) | Secure storage adapter; physical Android Keystore behavior still needs owner-device confirmation. |
| GitHub GraphQL and REST client (T-02) | Verified complete (CI) | API host pinned; read-only REST GET and GraphQL query; 28 tests pass. |
| GitHub settings screen (T-02) | Verified complete (CI) | Bilingual save/test/delete flow and AppShell route; live PAT/device verification pending. |
| Android release INTERNET permission (T-09) | Implemented, not yet verified | Injection and self-test added; awaiting CI and live device confirmation. |
| APK release build (T-02) | Verified complete (CI) | Earlier `app-release.apk` built and uploaded; artifact not independently inspected or device-installed. |
| Task cards and ledger (T-03) | Not started | T-02 merged; paused until T-09 device confirmation. |
| Seats and handoff (T-04) | Not started | Depends on T-03. |
| CI and APK browser (T-05) | Not started | Depends on T-02. |
| Inbox and notifications (T-06) | Not started | Depends on T-03 and T-05. |
| Repositories and activity (T-07) | Not started | Depends on T-02 and T-03. |

## Verification log
- 2026-12-09 — T-02 CI run 48312716121: analyzer green, 28/28 tests green, APK build/upload green, Ops and Script check green, agent memory audit green.
- T-09 code has been read back from GitHub; CI and device verification are pending.
