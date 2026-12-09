# HANDOFF.md — current start point

1. Read gateway `.agent/README.md`, Engineering in Charge and Flutter CI skills, then target `AGENTS.md`, project `.agent/README.md`, engineering rules and task card.
2. Main baseline includes T-04 correction PR #8, squash merge `3158bb6b06181820eb684d3a41c2e6f53fb1ccbe`.
3. PR #8 head `e79305856f5e960ea5d13004b346b755ccbb9543`: Ops `48385643415`, Script `48385643049`, Build APK `48385643570` all SUCCESS. T-04 is CI-verified, not device-verified.
4. T-05 PR #9 is open on `agent/seatC/T-05`. Code head before this documentation checkpoint: `e5cbcc90a889d4f5e4655f8f8275580241d11191`.
5. Latest T-05 CI for that head: Build APK `48386442998` IN_PROGRESS; Ops `48386443911` PENDING; Script check `48386442719` PENDING. Re-check PR #9 head and all runs before any merge.
6. T-05 now includes explicit no-follow redirect handling, strict GitHub archive URL validation, ZIP signature/size checks, no Authorization on external storage, cache hydration, no-token distinction, and an Android FileProvider share sheet for the saved ZIP.
7. Native Android files are generated on every CI run. The FileProvider, Kotlin method channel and cache-path bridge are injected by `tool/ci_android.sh`; self-tested in `tool/ci_android_selftest.sh`.
8. T-05 lane includes `lib/features/ci/**`, `lib/data/actions/**`, shell/localization integration, `test/ci/**`, shell/string tests, `tool/ci_android.sh` and `tool/ci_android_selftest.sh`. Never edit `pubspec.lock`.
9. After T-05 CI is green, inspect the APK artifact and then owner must install it and test live workflow listing plus a real artifact ZIP download/share on Android. CI alone does not verify device behavior.
10. GitHub access in the app remains read-only. No dispatch, rerun, cancel or mutation methods. Never expose the token.
