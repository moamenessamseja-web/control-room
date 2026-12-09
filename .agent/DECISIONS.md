# DECISIONS.md — owner decisions and scope

## Decided
- 2026-12-09 — Owner delegated routine engineering decisions and authorized the Engineer-in-Charge to execute rather than stop for routine technical approval.
- 2026-12-09 — Owner approved expanding T-02's lane to include the minimum app-shell integration needed to make the GitHub settings screen reachable, plus its navigation and strings regression tests.
- 2026-12-09 — GitHub access begins read-only. No workflow dispatch, merge, repository write, or other mutation capability in T-02.

## Frozen / out of scope
- `pubspec.lock` is frozen by `.ops/frozen.txt`.
- Never write or merge to `main`; owner performs merge after review and device confirmation.
- No backend, FCM, AI website automation, or GitHub write operations in the first wave.
- Never store or expose the GitHub token outside secure storage and the transient Authorization header.

## Open
- Fine-grained token permissions should be validated against the eventual read-only repository features before broad repository browsing is enabled.
