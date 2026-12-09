# BRIEF.md — owner direction

## 2026-12-09 — execution mandate

> "المستودع جاهز والهيكل الأساسي شغال. ابدأ بـ T-02: شاشة إدخال توكن GitHub → تخزين آمن → اختبار اتصال بـ GitHub API. استخدم flutter_secure_storage لـ KeyStore و http للطلبات. T-03 واللي تقدر عليه."
>
> "انت ستنتقل من المعماري الي التنفيذي، Execution."

**Engineering reading (not owner wording):**
- Build GrapAI Control Room as the personal Android operations console defined in `docs/BRIEF.md`.
- Execute the task queue in the authoritative `.ops/LEDGER.md`; do not skip dependencies.
- T-02 is the current owned task. T-03 depends on T-02 and must not start before T-02 is merged and the ledger marks it READY.
- Routine technical decisions belong to the Engineer-in-Charge. Ask the owner only for product, identity or irreversible decisions.
- A task is not complete because code was written. Report read/sanity/CI/artifact/device evidence separately.

## Working style
- Owner communicates in Arabic.
- Report directly, with concrete links, SHAs, CI evidence and outstanding verification.
- Do not make the owner perform routine engineering decisions or repeat project context.
