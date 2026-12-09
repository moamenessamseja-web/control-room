# Control Room

[العربية](README.ar.md) · A personal Android operations console for AI-assisted GitHub work: it reads the `.ops` task cards,
the generated ledger and the Actions runs of a repository, and tells the owner what needs a decision right now — which task,
which seat continues it, and the exact handoff prompt to paste — then leads to the APK the CI built.

- **Application ID:** `com.moamen.control_room` (fixed after the first install on a phone)
- **Flutter:** pinned in `.github/workflows/build-apk.yml` (3.47.9), built entirely in CI — no local SDK needed
- **Product brief:** [`docs/BRIEF.md`](docs/BRIEF.md) · **discovery and decisions:** [`docs/DISCOVERY.md`](docs/DISCOVERY.md)
- **Plan and task cards:** [`.ops/PLAN.md`](.ops/PLAN.md) and [`.ops/tasks/`](.ops/tasks)

## What it does (release 1)

1. Connects to a repository with a fine-grained GitHub token, stored in Android secure storage and never logged.
2. Shows every task card with its real coordination state; anything the app inferred is labelled **inferred**.
3. Surfaces explicit handoffs: next anonymous seat, a continuation prompt built from the card's `resume_hint`, copy, and open.
4. Browses the repository, its pull requests and recent commits.
5. Shows workflow runs, failures and the APK artifact, with a download path and install guidance.
6. Stays honest about what it cannot know — CI cannot see a seat die or a free tier run out.

Out of scope for release 1: any backend or FCM push, automated interaction with AI websites, graph visualisation, and any write to GitHub.

## Install from CI

`Actions` → `Build APK` → the latest green run → `Artifacts` → `android-apk` → unzip → install the `arm64-v8a` APK.
The first install fixes the application ID; changing it later requires uninstalling.

## Working in this repository

Read [`AGENTS.md`](AGENTS.md) first. Every task is a card in `.ops/tasks/`, the branch is `agent/<seat>/<task>`, the PR names
its card (`Ops-Task: T-xx`), and CI is the judge: `Ops` contract gate, `Build APK`, `Script check`.
Human-facing files are written in Arabic ([`LANGUAGE_POLICY.md`](LANGUAGE_POLICY.md)); code, configs and this README stay English.

Built from [Flutter-App-Template](https://github.com/moamenessamseja-web/Flutter-App-Template) on top of the
[Flutter-Android-Build](https://github.com/moamenessamseja-web/Flutter-Android-Build) gateway (`v1.3.1`).
