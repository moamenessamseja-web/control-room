# Changelog — completed implementation only

## 2026-12-09
- T-02 merged in PR #3; secure token storage, GitHub read client, settings and tests passed CI. Device connectivity later confirmed after T-09.
- T-09 merged in PR #4 as `a1c26e29fb2c92b12a12e435f4716f48539235cd`; INTERNET permission injected into generated Android manifest. CI #18/#22/#23 green; owner confirmed GitHub connection on device.
- T-03 merged in PR #5. Head `2c033f5fdd840d6204898ff360dfe2ab60b8181f`: Build APK, Ops and Script check all passed; owner manually downloaded the APK.
- T-04 integrated into main by PR #7 as `fc851ac8cd99df57237b17263cb63b20e38545dd`. Ops passed (`48371546877`), but Build APK failed in Analyze (`48371546410`) because the default-branch field is unused; the escaped interpolation also breaks the task-card URL. Follow-up fix required; no T-04 APK/device verification claimed.
