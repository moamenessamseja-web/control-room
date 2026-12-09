# Changelog — verified implementation

## 2026-12-09
- T-02 GitHub client and secure token storage merged and device connection confirmed after T-09.
- T-09 Android INTERNET permission fix merged; Script, Ops and APK CI passed.
- T-03 merged; commit `2c033f5fdd840d6204898ff360dfe2ab60b8181f` passed Build APK/Ops/Script and owner downloaded its APK.
- T-04 PR #7 merged as `fc851ac8cd99df57237b17263cb63b20e38545dd`; Ops passed but Build APK failed due unused default-branch field and escaped URL interpolation.
- T-04 corrective PR #8 adds a pure URL helper, regression tests, and removes the unused local. CI pending; no device verification claimed.
- T-05 PR #9 implements CI runs/jobs/artifacts and secure download. Its CI build awaits the T-04 correction and branch synchronization.
