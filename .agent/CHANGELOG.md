# Changelog — completed implementation only

## 2026-12-09
- T-02 merged in PR #3; token, GitHub read client, settings and tests passed CI. Device connectivity later confirmed after T-09.
- T-09 merged in PR #4 as `a1c26e29fb2c92b12a12e435f4716f48539235cd`; INTERNET permission injected into generated Android manifest. CI #18/#22/#23 green; owner confirmed GitHub connection on device.
- T-03 implementation branch adds task-card/front-matter parsing, ops-ledger parsing, GitHub task fetching, SharedPreferences cache/offline fallback, grouped task list/detail UI, Arabic/English strings, and navigation/tests. Pending PR CI; do not call it complete before CI passes.
