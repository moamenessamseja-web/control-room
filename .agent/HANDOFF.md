# HANDOFF.md — 60-second start

1. Read gateway `.agent/README.md`, Engineering in Charge skill, Flutter CI skill, then this repository's `AGENTS.md` and `.agent/README.md`.
2. Current main baseline: `336f74fdfbb4ff34cae2d86b3421e14cbbd6c91b` (PR #13 merged). T-06 implementation is in main; PR-head Ops/Script check/Build APK passed, and post-merge Ops/Build APK passed.
3. The LEDGER on `ops-ledger` is stale because PR #13 merged T-06 with `state: in_progress`. This reconciliation updates the card; never edit LEDGER manually. After this PR merges, verify T-06 DONE and T-07 READY before routing.
4. T-06 is implemented: a real inbox screen wired into the shell, items built from the task cards, the ops ledger, the Actions runs and the real state of the pull requests, ordered by confirmed CI failure, then owner decision, then ready card without a seat.
5. T-06 notifications: `flutter_local_notifications` 17.2.4 and `timezone` 0.9.4 pinned in `pubspec.yaml`, `notifications` in `tool/android_features.txt`, the plugin behind an injectable backend, the app preference separated from the Android permission.
6. T-06 deduplication: the first sync is a silent baseline, the identity of every announced event is persisted across restarts, and a failed permission or a failing notification never fails the sync.
7. T-06 honesty: a cached copy is shown with the time of the last sync and never announces anything; 401/403/404/rate-limit and a missing token stay visible errors; the screen states what the app cannot know about a seat, a credit or a missing external update.
8. T-06 lane: `lib/domain/inbox/**`, `lib/features/inbox/**`, `lib/data/sync/**`, `lib/data/notifications/**`, `lib/ui/shell.dart`, `lib/ui/strings.dart`, `lib/data/settings.dart`, `pubspec.yaml`, `tool/android_features.txt`, `test/inbox/**`, `test/shell_test.dart`, `test/strings_test.dart`. Never touch `pubspec.lock` and never add `android/`.
9. Local evidence with the CI Flutter version (3.47.9): analyzer without warnings or errors, 183 tests green, `tool/ci_android_selftest.sh` 39/39, and the Android injection checked against a real `flutter create` scaffold.
10. Keep GitHub access read-only. No workflow dispatch, rerun, cancel, merge, or repository writes. Never expose the token.
11. Remaining device verification: confirm the Android permission prompt, one genuinely new notification, and no duplicate after restart or another sync. APK download is confirmed; these notification behaviors are not.
12. Start T-07 only after this reconciliation is merged and the regenerated ledger explicitly lists T-07 as READY; route the seat from the gateway script and branch from the newest main.
