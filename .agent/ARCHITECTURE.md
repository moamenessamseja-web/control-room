# ARCHITECTURE.md — current architecture 2026-12-09

## Layers
- Startup: `lib/main.dart` opens non-secret preferences, loads `AppSettings`, then starts `App`.
- Root: `lib/app.dart` applies locale, RTL/LTR direction and theme.
- Shell: `lib/ui/shell.dart` owns drawer navigation and fast bottom destinations.
- Feature UI: `lib/features/settings/settings_page.dart` owns GitHub token entry, test and delete actions.
- Data: `lib/data/secure_token.dart` owns the secure token interface and Android secure-storage adapter.
- Data: `lib/data/github/github_transport.dart` isolates HTTP; `github_client.dart` owns authenticated GraphQL and REST requests.
- Domain: `lib/domain/github/github_errors.dart` holds API error, rate-limit and connection result models.
- Shared text: `lib/ui/strings.dart` is the Arabic/English source of truth.

## GitHub connection flow
```
Settings screen
  -> GitHubTokenStore
     -> flutter_secure_storage (Android Keystore-backed)
  -> GitHubClient
     -> token read from secure storage
     -> GitHubTransport
        -> api.github.com/graphql (GraphQL)
        -> api.github.com/<read-only REST path>
  -> normalized result / error
  -> settings UI (login + rate-limit details or localized error)
```

## Security boundaries
- Only the client adds the Authorization header.
- Transport receives requests only after the client constructs an api.github.com URI.
- REST is GET-only; GraphQL is POST query-only in this task.
- Tests inject fake token storage and fake transport; no network or real secrets.
- No token is copied to preferences, local files, logs, error messages or visible UI.

## Known limits
- The Android Keystore plugin path has not yet been exercised on the owner's phone.
- GitHub token scope guidance is shown in product copy but a live fine-grained token has not yet been tested.
- API write/mutation methods are intentionally absent in this wave.
