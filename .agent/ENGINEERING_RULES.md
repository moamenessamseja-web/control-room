# ENGINEERING_RULES.md — Control Room

## 1. Definition of done
A feature is not complete because its screen renders. It must use real data, persist required state, handle failures honestly, include regression tests, pass CI, and state what still requires owner-device verification.

## 2. Verified stack and constraints
- Flutter Android; pinned Flutter version: 3.47.9 in `.github/workflows/build-apk.yml`.
- Package: `control_room`; applicationId: `com.moamen.control_room`. Do not change after first installation.
- App state: `ChangeNotifier` + `InheritedNotifier` / `ListenableBuilder`; no Provider or Riverpod.
- Layers: `lib/domain` is pure Dart; `lib/data` owns integrations and persistence; `lib/features` owns feature UI; `lib/ui` owns shell, theme and bilingual strings.
- Arabic is default RTL; English is LTR. All visible strings go through `lib/ui/strings.dart`.
- Android scaffold is generated in CI. Do not commit `android/`; native changes go through `tool/ci_android.sh`.
- CI compiles, analyzes and tests. There is no local Flutter SDK in the HTTP-only execution environment.
- `pubspec.lock` is frozen by `.ops/frozen.txt`. Never modify it in a task PR. CI runs `flutter pub get` and reports resolved versions.

## 3. GitHub integration rules
- Fine-grained PAT; request read-only repository permissions for current wave.
- Token is stored only through `flutter_secure_storage` (Android Keystore-backed platform storage).
- Never log, print, display, commit, or include token in a prompt or notification.
- Authenticated requests are pinned to `api.github.com`; never accept arbitrary request hosts.
- GraphQL is for repository relationships; REST is for Actions and endpoints not supported by GraphQL.
- This wave is read-only. Do not add dispatch, merge, write, or mutation capabilities.
- Distinguish 401, 403 permission failures, 403/429 rate limits, 404, and network failures.

## 4. Reuse map
| Need | Existing source |
|---|---|
| App shell and navigation | `lib/ui/shell.dart`, `lib/ui/destinations.dart` |
| Arabic/English text | `lib/ui/strings.dart` |
| App settings and non-secret preferences | `lib/data/settings.dart`, `lib/data/prefs_storage.dart` |
| Flutter and Android build | `.github/workflows/build-apk.yml` + gateway reusable workflow |
| Dependency and platform recipes | `docs/RECIPES.md` |
| Task contract and queue | `.ops/tasks/`, `.ops/LEDGER.md` |

## 5. Testing
- Inject `GitHubTransport`; tests must never use the network.
- Every API error mapping gets a test.
- Every visible flow gets a widget test for success and failure where practical.
- Run analyzer, all tests and APK build in CI. A green build is not device verification.
- Do not weaken or delete existing tests to obtain a green build.

## 6. Delivery
- Branch format: `agent/<anonymous-seat>/<task-id>`.
- One task = one PR. PR body must contain `Ops-Task: T-xx`.
- Update only the task's lane and its card front-matter.
- Never push to `main`, force-push, or merge. Owner merges after review/device test.
- Never edit the generated `.ops/LEDGER.md` by hand.
- Update `.agent/` state and handoff after implementation/CI evidence changes.
