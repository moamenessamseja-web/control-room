# implementation.md — feature inventory

Statuses: **Verified complete** · **Implemented, not yet verified** · **Partially implemented** · **Not started** · **Blocked** · **Deferred by product decision**.

| Area | Status | Evidence / limits |
|---|---|---|
| App identity and shell (T-00/T-01) | Implemented, not yet verified | CI green per ops ledger; owner device confirmation not recorded. |
| Secure GitHub token storage (T-02) | Implemented, not yet verified | `flutter_secure_storage` adapter and injectable storage contract added; CI pending. |
| GitHub GraphQL and REST client (T-02) | Implemented, not yet verified | API host pinned; read-only GET and GraphQL POST; fake transport tests added; CI pending. |
| GitHub settings screen (T-02) | Implemented, not yet verified | Token save/test/delete and bilingual labels; widget tests added; CI pending. |
| Task cards and ledger (T-03) | Not started | Waiting for T-02 merge. |
| Seats and handoff (T-04) | Not started | Depends on T-03. |
| CI and APK browser (T-05) | Not started | Depends on T-02. |
| Inbox and notifications (T-06) | Not started | Depends on T-03 and T-05. |
| Repositories and activity (T-07) | Not started | Depends on T-02 and T-03. |

## Verification log
No T-02 CI run or owner-device verification recorded yet.
